import ApplicationServices
import AppKit
import CoreGraphics
import Foundation

struct DiscoveredWindow {
    let record: WindowRecord
    let element: AXUIElement
}

protocol WindowDiscovering {
    func discoverWindows() -> [DiscoveredWindow]
}

final class AXWindowDiscoveryService: WindowDiscovering {
    private let ignoredBundleIdentifiers: Set<String>

    init(ignoredBundleIdentifiers: Set<String>) {
        self.ignoredBundleIdentifiers = ignoredBundleIdentifiers
    }

    func discoverWindows() -> [DiscoveredWindow] {
        let runningApps = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .filter { !$0.isHidden }
            .filter { app in
                guard let bundleIdentifier = app.bundleIdentifier else {
                    return true
                }
                return !ignoredBundleIdentifiers.contains(bundleIdentifier)
            }

        var discoveredWindows: [DiscoveredWindow] = []

        for app in runningApps {
            guard let appName = app.localizedName else {
                continue
            }
            let appElement = AXUIElementCreateApplication(app.processIdentifier)
            guard let windows: [AXUIElement] = appElement.copyArray(attribute: kAXWindowsAttribute as CFString) else {
                continue
            }

            let appDiscovered: [DiscoveredWindow] = windows.compactMap { (windowElement: AXUIElement) -> DiscoveredWindow? in
                guard
                    let role: String = windowElement.copy(attribute: kAXRoleAttribute as CFString),
                    role == kAXWindowRole as String
                else {
                    return nil
                }

                if let isMinimized: Bool = windowElement.copy(attribute: kAXMinimizedAttribute as CFString), isMinimized {
                    return nil
                }

                guard
                    let frame = windowElement.frameValue()
                else {
                    return nil
                }

                let title = (windowElement.copy(attribute: kAXTitleAttribute as CFString) as String?)?
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

                guard frame.size.width > 0, frame.size.height > 0 else {
                    return nil
                }

                let screenName = Self.screenName(for: frame)

                let record = WindowRecord(
                    appName: appName,
                    bundleIdentifier: app.bundleIdentifier,
                    pid: app.processIdentifier,
                    title: title,
                    screenName: screenName,
                    frame: frame
                )
                return DiscoveredWindow(record: record, element: windowElement)
            }
            discoveredWindows.append(contentsOf: appDiscovered)
        }

        return discoveredWindows
    }

    private static func screenName(for frame: CGRect) -> String {
        let center = CGPoint(x: frame.midX, y: frame.midY)
        for screen in NSScreen.screens where screen.frame.contains(center) {
            return screen.localizedName
        }
        return "Unknown"
    }
}

private extension AXUIElement {
    func copy<T>(attribute: CFString) -> T? {
        var value: AnyObject?
        let status = AXUIElementCopyAttributeValue(self, attribute, &value)
        guard status == .success else {
            return nil
        }
        return value as? T
    }

    func copyArray<T>(attribute: CFString) -> [T]? {
        copy(attribute: attribute)
    }

    func frameValue() -> CGRect? {
        guard
            let positionValue: AXValue = copy(attribute: kAXPositionAttribute as CFString),
            let sizeValue: AXValue = copy(attribute: kAXSizeAttribute as CFString)
        else {
            return nil
        }

        var point = CGPoint.zero
        var size = CGSize.zero
        guard
            AXValueGetType(positionValue) == .cgPoint,
            AXValueGetValue(positionValue, .cgPoint, &point),
            AXValueGetType(sizeValue) == .cgSize,
            AXValueGetValue(sizeValue, .cgSize, &size)
        else {
            return nil
        }

        return CGRect(origin: point, size: size)
    }
}
