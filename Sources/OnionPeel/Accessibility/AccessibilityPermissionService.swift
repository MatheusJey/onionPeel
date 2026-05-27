import ApplicationServices
import AppKit
import Foundation

protocol AccessibilityPermissionChecking {
    func isTrusted(prompt: Bool) -> Bool
    func openSystemSettings()
}

final class AccessibilityPermissionService: AccessibilityPermissionChecking {
    func isTrusted(prompt: Bool = false) -> Bool {
        if prompt {
            let options = ["AXTrustedCheckOptionPrompt" as CFString: true] as CFDictionary
            return AXIsProcessTrustedWithOptions(options)
        }
        return AXIsProcessTrusted()
    }

    func openSystemSettings() {
        guard
            let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
        else {
            return
        }
        NSWorkspace.shared.open(url)
    }
}
