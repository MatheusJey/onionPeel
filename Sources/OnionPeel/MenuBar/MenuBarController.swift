import AppKit
import Foundation

@MainActor
final class MenuBarController: NSObject {
    var onSaveLayout: (() -> Void)?
    var onRestoreLayout: (() -> Void)?
    var onChangeAutoSave: ((AutoSaveInterval) -> Void)?
    var onToggleRestoreOnDisplayChange: ((Bool) -> Void)?
    var onCheckAccessibility: (() -> Void)?
    var onOpenSettings: (() -> Void)?
    var onQuit: (() -> Void)?

    private let statusItem: NSStatusItem
    private let menu: NSMenu

    private let saveItem = NSMenuItem(title: "Save Layout", action: #selector(saveLayoutTapped), keyEquivalent: "s")
    private let restoreItem = NSMenuItem(title: "Restore Layout", action: #selector(restoreLayoutTapped), keyEquivalent: "r")
    private let autoSaveItem = NSMenuItem(title: "Auto-save", action: nil, keyEquivalent: "")
    private let restoreOnDisplayChangeItem = NSMenuItem(
        title: "Restore on Display Change",
        action: #selector(restoreOnDisplayChangeTapped),
        keyEquivalent: ""
    )
    private let currentStatusItem = NSMenuItem(title: "Current Status: Ready", action: nil, keyEquivalent: "")
    private let shortcutsItem = NSMenuItem(
        title: "Shortcuts: Save ^⌘S, Restore ^⌘R",
        action: nil,
        keyEquivalent: ""
    )
    private let openSettingsItem = NSMenuItem(title: "Open Settings", action: #selector(openSettingsTapped), keyEquivalent: "")
    private let permissionItem = NSMenuItem(
        title: "Check Accessibility Permission",
        action: #selector(checkAccessibilityTapped),
        keyEquivalent: ""
    )
    private let quitItem = NSMenuItem(title: "Quit OnionPeel", action: #selector(quitTapped), keyEquivalent: "q")

    private var autoSaveIntervalItems: [AutoSaveInterval: NSMenuItem] = [:]
    private var restoreOnDisplayChangeEnabled = true

    override init() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        menu = NSMenu(title: "OnionPeel")
        super.init()

        statusItem.button?.title = ""
        statusItem.button?.image = Self.makeOnionLogoImage()
        statusItem.button?.imagePosition = .imageOnly
        setupMenu()
    }

    func apply(settings: AppSettings, status: String) {
        restoreOnDisplayChangeEnabled = settings.restoreOnDisplayChange
        updateAutoSaveMenuSelection(settings.autoSaveInterval)
        restoreOnDisplayChangeItem.state = settings.restoreOnDisplayChange ? .on : .off
        currentStatusItem.title = "Current Status: \(status)"
    }

    private func setupMenu() {
        saveItem.target = self
        saveItem.keyEquivalentModifierMask = [.command, .control]

        restoreItem.target = self
        restoreItem.keyEquivalentModifierMask = [.command, .control]

        restoreOnDisplayChangeItem.target = self
        openSettingsItem.target = self
        permissionItem.target = self

        currentStatusItem.isEnabled = false
        shortcutsItem.isEnabled = false

        let autoSaveMenu = NSMenu(title: "Auto-save")
        AutoSaveInterval.allCases.forEach { interval in
            let item = NSMenuItem(
                title: interval.displayName,
                action: #selector(autoSaveIntervalTapped(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = interval.rawValue
            autoSaveMenu.addItem(item)
            autoSaveIntervalItems[interval] = item
        }
        autoSaveItem.submenu = autoSaveMenu

        quitItem.target = self

        menu.addItem(saveItem)
        menu.addItem(restoreItem)
        menu.addItem(autoSaveItem)
        menu.addItem(restoreOnDisplayChangeItem)
        menu.addItem(.separator())
        menu.addItem(currentStatusItem)
        menu.addItem(shortcutsItem)
        menu.addItem(openSettingsItem)
        menu.addItem(permissionItem)
        menu.addItem(.separator())
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    private func updateAutoSaveMenuSelection(_ selected: AutoSaveInterval) {
        autoSaveIntervalItems.forEach { interval, item in
            item.state = interval == selected ? .on : .off
        }
    }

    private static func makeOnionLogoImage() -> NSImage {
        let size = NSSize(width: 19, height: 19)
        let image = NSImage(size: size)
        image.isTemplate = true

        image.lockFocus()
        NSColor.black.setStroke()

        func makePath(_ build: (NSBezierPath) -> Void) -> NSBezierPath {
            let path = NSBezierPath()
            path.lineWidth = 1.45
            path.lineCapStyle = .round
            path.lineJoinStyle = .round
            build(path)
            return path
        }

        let outer = makePath { path in
            path.move(to: NSPoint(x: 11.35, y: 15.25))
            path.curve(
                to: NSPoint(x: 16.9, y: 7.7),
                controlPoint1: NSPoint(x: 14.1, y: 13.2),
                controlPoint2: NSPoint(x: 16.9, y: 10.9)
            )
            path.curve(
                to: NSPoint(x: 12.7, y: 2.5),
                controlPoint1: NSPoint(x: 16.9, y: 5.2),
                controlPoint2: NSPoint(x: 15.2, y: 3.3)
            )
            path.curve(
                to: NSPoint(x: 10.5, y: 1.6),
                controlPoint1: NSPoint(x: 11.8, y: 2.25),
                controlPoint2: NSPoint(x: 11.15, y: 1.9)
            )
            path.curve(
                to: NSPoint(x: 9.5, y: 1.15),
                controlPoint1: NSPoint(x: 10.1, y: 1.4),
                controlPoint2: NSPoint(x: 9.8, y: 1.25)
            )
            path.curve(
                to: NSPoint(x: 8.5, y: 1.6),
                controlPoint1: NSPoint(x: 9.2, y: 1.25),
                controlPoint2: NSPoint(x: 8.9, y: 1.4)
            )
            path.curve(
                to: NSPoint(x: 6.3, y: 2.5),
                controlPoint1: NSPoint(x: 7.85, y: 1.9),
                controlPoint2: NSPoint(x: 7.2, y: 2.25)
            )
            path.curve(
                to: NSPoint(x: 2.1, y: 7.7),
                controlPoint1: NSPoint(x: 3.8, y: 3.3),
                controlPoint2: NSPoint(x: 2.1, y: 5.2)
            )
            path.curve(
                to: NSPoint(x: 7.65, y: 15.25),
                controlPoint1: NSPoint(x: 2.1, y: 10.9),
                controlPoint2: NSPoint(x: 4.9, y: 13.2)
            )
        }

        let stem = makePath { path in
            path.move(to: NSPoint(x: 9.5, y: 17.8))
            path.line(to: NSPoint(x: 9.5, y: 15.1))
            path.move(to: NSPoint(x: 9.5, y: 16.45))
            path.curve(
                to: NSPoint(x: 12.0, y: 17.4),
                controlPoint1: NSPoint(x: 10.15, y: 17.3),
                controlPoint2: NSPoint(x: 11.05, y: 17.7)
            )
            path.move(to: NSPoint(x: 9.5, y: 16.45))
            path.line(to: NSPoint(x: 7.0, y: 16.75))
        }

        let leftLayer = makePath { path in
            path.move(to: NSPoint(x: 7.35, y: 13.65))
            path.curve(
                to: NSPoint(x: 5.1, y: 7.55),
                controlPoint1: NSPoint(x: 5.85, y: 11.1),
                controlPoint2: NSPoint(x: 5.1, y: 9.0)
            )
            path.curve(
                to: NSPoint(x: 6.35, y: 4.5),
                controlPoint1: NSPoint(x: 5.1, y: 6.45),
                controlPoint2: NSPoint(x: 5.45, y: 5.35)
            )
        }

        let rightLayer = makePath { path in
            path.move(to: NSPoint(x: 11.65, y: 13.65))
            path.curve(
                to: NSPoint(x: 13.9, y: 7.55),
                controlPoint1: NSPoint(x: 13.15, y: 11.1),
                controlPoint2: NSPoint(x: 13.9, y: 9.0)
            )
            path.curve(
                to: NSPoint(x: 12.65, y: 4.5),
                controlPoint1: NSPoint(x: 13.9, y: 6.45),
                controlPoint2: NSPoint(x: 13.55, y: 5.35)
            )
        }

        let centerLayer = makePath { path in
            path.move(to: NSPoint(x: 9.5, y: 13.1))
            path.line(to: NSPoint(x: 9.5, y: 4.1))
        }

        outer.stroke()
        stem.stroke()
        leftLayer.stroke()
        rightLayer.stroke()
        centerLayer.stroke()

        image.unlockFocus()
        return image
    }

    @objc private func saveLayoutTapped() {
        onSaveLayout?()
    }

    @objc private func restoreLayoutTapped() {
        onRestoreLayout?()
    }

    @objc private func autoSaveIntervalTapped(_ sender: NSMenuItem) {
        guard
            let raw = sender.representedObject as? Int,
            let interval = AutoSaveInterval(rawValue: raw)
        else {
            return
        }
        onChangeAutoSave?(interval)
    }

    @objc private func restoreOnDisplayChangeTapped() {
        onToggleRestoreOnDisplayChange?(!restoreOnDisplayChangeEnabled)
    }

    @objc private func checkAccessibilityTapped() {
        onCheckAccessibility?()
    }

    @objc private func openSettingsTapped() {
        onOpenSettings?()
    }

    @objc private func quitTapped() {
        onQuit?()
    }
}
