import AppKit
import Foundation

@MainActor
final class AppCoordinator {
    private let permissionService: AccessibilityPermissionChecking
    private let discoveryService: WindowDiscovering
    private let layoutStore: WindowLayoutStore
    private let settingsStore: SettingsStore
    private let restoreService: WindowRestoreService
    private let autoSaveScheduler: AutoSaveScheduler
    private let displayWatcher: DisplayWatcher
    private let menuBarController: MenuBarController

    private var settings: AppSettings
    private var pendingRestoreWorkItem: DispatchWorkItem?
    private var displayChangeGeneration = 0

    private let displayStabilizationPollInterval: TimeInterval = 0.75
    private let requiredStableDisplayChecks = 3
    private let maxDisplayStabilizationWait: TimeInterval = 20

    init(
        permissionService: AccessibilityPermissionChecking = AccessibilityPermissionService(),
        layoutStore: WindowLayoutStore = WindowLayoutStore(),
        settingsStore: SettingsStore = SettingsStore(),
        restoreService: WindowRestoreService = WindowRestoreService(),
        autoSaveScheduler: AutoSaveScheduler = AutoSaveScheduler(),
        displayWatcher: DisplayWatcher = DisplayWatcher(),
        menuBarController: MenuBarController = MenuBarController()
    ) {
        self.permissionService = permissionService
        self.layoutStore = layoutStore
        self.settingsStore = settingsStore
        self.restoreService = restoreService
        self.autoSaveScheduler = autoSaveScheduler
        self.displayWatcher = displayWatcher
        self.menuBarController = menuBarController
        settings = settingsStore.load()

        var ignoredBundleIdentifiers: Set<String> = [
            "com.apple.systempreferences",
            "com.apple.SystemSettings",
            "com.apple.loginwindow",
        ]
        if let bundleIdentifier = Bundle.main.bundleIdentifier {
            ignoredBundleIdentifiers.insert(bundleIdentifier)
        }
        discoveryService = AXWindowDiscoveryService(ignoredBundleIdentifiers: ignoredBundleIdentifiers)
    }

    func start() {
        menuBarController.onSaveLayout = { [weak self] in
            self?.saveManualLayout()
        }
        menuBarController.onRestoreLayout = { [weak self] in
            self?.restoreLayout(kind: .manual, sourceLabel: "manual", interactive: true)
        }
        menuBarController.onChangeAutoSave = { [weak self] interval in
            self?.updateAutoSaveInterval(interval)
        }
        menuBarController.onToggleRestoreOnDisplayChange = { [weak self] enabled in
            self?.updateRestoreOnDisplayChange(enabled)
        }
        menuBarController.onCheckAccessibility = { [weak self] in
            self?.checkAccessibilityPermission()
        }
        menuBarController.onOpenSettings = { [weak self] in
            self?.openSettingsLocation()
        }
        menuBarController.onQuit = {
            NSApplication.shared.terminate(nil)
        }

        menuBarController.apply(settings: settings, status: "Ready")
        configureAutoSaveScheduler()
        displayWatcher.start { [weak self] in
            self?.handleDisplayChange()
        }
    }

    func stop() {
        autoSaveScheduler.stop()
        displayWatcher.stop()
    }

    private func saveManualLayout() {
        guard ensureAccessibilityTrusted(interactive: true) else {
            return
        }

        guard NSScreen.screens.count >= settings.minimumDisplayCount else {
            updateStatus("Manual save skipped: connect at least two displays")
            return
        }

        let discovered = discoveryService.discoverWindows()
        let snapshot = buildSnapshot(from: discovered.map(\.record))

        do {
            try layoutStore.save(snapshot: snapshot, kind: .manual)
            updateStatus("Layout saved: \(snapshot.windows.count) windows")
        } catch {
            updateStatus("Save failed: \(error.localizedDescription)")
        }
    }

    private func autoSaveLayout() {
        guard permissionService.isTrusted(prompt: false) else {
            return
        }
        guard NSScreen.screens.count >= settings.minimumDisplayCount else {
            return
        }

        let discovered = discoveryService.discoverWindows()
        let snapshot = buildSnapshot(from: discovered.map(\.record))

        do {
            try layoutStore.save(snapshot: snapshot, kind: .autoSave)
            updateStatus("Auto-save updated: \(snapshot.windows.count) windows")
        } catch {
            updateStatus("Auto-save failed: \(error.localizedDescription)")
        }
    }

    private func restoreLayout(kind: SnapshotKind, sourceLabel: String, interactive: Bool) {
        guard ensureAccessibilityTrusted(interactive: interactive) else {
            return
        }

        let snapshot: LayoutSnapshot
        do {
            guard let loaded = try layoutStore.load(kind: kind) else {
                updateStatus("No \(sourceLabel) layout found")
                return
            }
            snapshot = loaded
        } catch {
            updateStatus("Unable to load \(sourceLabel) layout")
            return
        }

        let discovered = discoveryService.discoverWindows()
        let result = restoreService.restore(snapshot: snapshot, discoveredWindows: discovered)
        updateStatus("Layout restored: \(result.restored) restored, \(result.skipped) skipped, \(result.failed) failed")
    }

    private func updateAutoSaveInterval(_ interval: AutoSaveInterval) {
        settings = settings.withAutoSaveInterval(interval)
        persistSettings()
        configureAutoSaveScheduler()
        updateStatus("Auto-save set to \(interval.displayName)")
    }

    private func updateRestoreOnDisplayChange(_ enabled: Bool) {
        settings = settings.withRestoreOnDisplayChange(enabled)
        persistSettings()
        menuBarController.apply(settings: settings, status: currentStatus())
        updateStatus("Restore on display change \(enabled ? "enabled" : "disabled")")
    }

    private func configureAutoSaveScheduler() {
        autoSaveScheduler.update(interval: settings.autoSaveInterval) { [weak self] in
            self?.autoSaveLayout()
        }
        menuBarController.apply(settings: settings, status: currentStatus())
    }

    private func handleDisplayChange() {
        guard settings.restoreOnDisplayChange else {
            return
        }

        displayChangeGeneration += 1
        let generation = displayChangeGeneration
        pendingRestoreWorkItem?.cancel()
        let item = DispatchWorkItem { [weak self] in
            self?.waitForStableDisplaysAndRestore(
                generation: generation,
                previousSignature: nil,
                stableChecks: 0,
                elapsed: 0
            )
        }
        pendingRestoreWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + settings.restoreDelaySeconds, execute: item)
    }

    private func waitForStableDisplaysAndRestore(
        generation: Int,
        previousSignature: String?,
        stableChecks: Int,
        elapsed: TimeInterval
    ) {
        guard generation == displayChangeGeneration else {
            return
        }

        let displayCount = NSScreen.screens.count
        if displayCount < settings.minimumDisplayCount {
            scheduleStabilityCheck(
                generation: generation,
                previousSignature: nil,
                stableChecks: 0,
                elapsed: elapsed + displayStabilizationPollInterval
            )
            return
        }

        let signature = currentDisplaySignature()
        let nextStableChecks = signature == previousSignature ? stableChecks + 1 : 1

        if nextStableChecks >= requiredStableDisplayChecks {
            restoreLayout(kind: .autoSave, sourceLabel: "auto-save", interactive: false)
            return
        }

        if elapsed >= maxDisplayStabilizationWait {
            updateStatus("Displays still changing, restoring now")
            restoreLayout(kind: .autoSave, sourceLabel: "auto-save", interactive: false)
            return
        }

        scheduleStabilityCheck(
            generation: generation,
            previousSignature: signature,
            stableChecks: nextStableChecks,
            elapsed: elapsed + displayStabilizationPollInterval
        )
    }

    private func scheduleStabilityCheck(
        generation: Int,
        previousSignature: String?,
        stableChecks: Int,
        elapsed: TimeInterval
    ) {
        pendingRestoreWorkItem?.cancel()
        let item = DispatchWorkItem { [weak self] in
            self?.waitForStableDisplaysAndRestore(
                generation: generation,
                previousSignature: previousSignature,
                stableChecks: stableChecks,
                elapsed: elapsed
            )
        }
        pendingRestoreWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + displayStabilizationPollInterval, execute: item)
    }

    private func currentDisplaySignature() -> String {
        NSScreen.screens
            .map { screen -> String in
                let frame = screen.frame.integral
                return "\(screen.localizedName)|\(Int(frame.origin.x))|\(Int(frame.origin.y))|\(Int(frame.width))|\(Int(frame.height))"
            }
            .sorted()
            .joined(separator: ";")
    }

    private func checkAccessibilityPermission() {
        if permissionService.isTrusted(prompt: false) {
            updateStatus("Accessibility permission is enabled")
        } else {
            updateStatus("Accessibility permission required")
            permissionService.openSystemSettings()
        }
    }

    private func openSettingsLocation() {
        let supportDirectory = layoutStore.supportDirectoryURL()
        do {
            try FileManager.default.createDirectory(at: supportDirectory, withIntermediateDirectories: true)
            NSWorkspace.shared.activateFileViewerSelecting([supportDirectory])
            updateStatus("Opened settings folder")
        } catch {
            updateStatus("Unable to open settings folder")
        }
    }

    private func ensureAccessibilityTrusted(interactive: Bool) -> Bool {
        if permissionService.isTrusted(prompt: false) {
            return true
        }

        guard interactive else {
            updateStatus("Accessibility permission required")
            return false
        }

        _ = permissionService.isTrusted(prompt: true)
        if permissionService.isTrusted(prompt: false) {
            return true
        }

        updateStatus("Accessibility permission required")
        permissionService.openSystemSettings()
        return false
    }

    private func buildSnapshot(from windows: [WindowRecord]) -> LayoutSnapshot {
        let screens = NSScreen.screens.enumerated().map { index, screen -> ScreenRecord in
            let screenNumber = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber
            let id = "screen-\(screenNumber?.intValue ?? index + 1)"
            return ScreenRecord(id: id, name: screen.localizedName, frame: RectRecord(rect: screen.frame))
        }
        let signature = screens.map(\.name).sorted().joined(separator: "|")
        return LayoutSnapshot(
            savedAt: Date(),
            screenSignature: signature,
            screens: screens,
            windows: windows
        )
    }

    private var statusMessage: String = "Ready"

    private func updateStatus(_ message: String) {
        statusMessage = message
        menuBarController.apply(settings: settings, status: message)
    }

    private func currentStatus() -> String {
        statusMessage
    }

    private func persistSettings() {
        do {
            try settingsStore.save(settings)
        } catch {
            updateStatus("Failed to save settings")
        }
    }
}
