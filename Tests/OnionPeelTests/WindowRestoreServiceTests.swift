import ApplicationServices
import AppKit
import CoreGraphics
import Foundation
import Testing
@testable import OnionPeel

struct WindowRestoreServiceTests {
    @Test("Restore maps window frame relative to saved screen geometry")
    func restoresWithRelativeScreenMapping() {
        guard let currentScreen = NSScreen.screens.first else {
            Issue.record("No screen is available for test")
            return
        }

        let screenName = currentScreen.localizedName
        let savedScreenFrame = CGRect(
            x: currentScreen.frame.origin.x + 100,
            y: currentScreen.frame.origin.y + 50,
            width: currentScreen.frame.width,
            height: currentScreen.frame.height
        )
        let savedWindowFrame = CGRect(
            x: savedScreenFrame.origin.x + 20,
            y: savedScreenFrame.origin.y + 30,
            width: 800,
            height: 600
        )

        let snapshot = LayoutSnapshot(
            savedAt: Date(),
            screenSignature: screenName,
            screens: [ScreenRecord(id: "screen-1", name: screenName, frame: RectRecord(rect: savedScreenFrame))],
            windows: [
                WindowRecord(
                    appName: "Safari",
                    bundleIdentifier: "com.apple.Safari",
                    pid: 1,
                    title: "Docs",
                    screenName: screenName,
                    frame: savedWindowFrame
                ),
            ]
        )

        let discovered = [
            DiscoveredWindow(
                record: WindowRecord(
                    appName: "Safari",
                    bundleIdentifier: "com.apple.Safari",
                    pid: 2,
                    title: "Docs",
                    screenName: screenName,
                    frame: CGRect(x: 0, y: 0, width: 500, height: 400)
                ),
                element: AXUIElementCreateSystemWide()
            ),
        ]

        let mutator = MockWindowMutator()
        let service = WindowRestoreService(mutator: mutator)

        let result = service.restore(snapshot: snapshot, discoveredWindows: discovered)

        let expected = CGRect(
            x: currentScreen.frame.origin.x + 20,
            y: currentScreen.frame.origin.y + 30,
            width: 800,
            height: 600
        )

        #expect(result.restored == 1)
        #expect(mutator.receivedFrames == [expected])
    }

    @Test("Restore falls back to raw frame when target screen does not exist")
    func fallsBackForMissingScreen() {
        let snapshot = LayoutSnapshot(
            savedAt: Date(),
            screenSignature: "Missing",
            screens: [ScreenRecord(id: "screen-1", name: "Missing Display", frame: RectRecord(rect: .zero))],
            windows: [
                WindowRecord(
                    appName: "Terminal",
                    bundleIdentifier: "com.apple.Terminal",
                    pid: 1,
                    title: "zsh",
                    screenName: "Missing Display",
                    frame: CGRect(x: 10, y: 10, width: 400, height: 300)
                ),
            ]
        )

        let discovered = [
            DiscoveredWindow(
                record: WindowRecord(
                    appName: "Terminal",
                    bundleIdentifier: "com.apple.Terminal",
                    pid: 2,
                    title: "zsh",
                    screenName: "Current",
                    frame: CGRect(x: 0, y: 0, width: 100, height: 100)
                ),
                element: AXUIElementCreateSystemWide()
            ),
        ]

        let mutator = MockWindowMutator()
        let service = WindowRestoreService(mutator: mutator)

        let result = service.restore(snapshot: snapshot, discoveredWindows: discovered)

        #expect(result.restored == 1)
        #expect(result.skipped == 0)
        #expect(mutator.receivedFrames == [CGRect(x: 10, y: 10, width: 400, height: 300)])
    }
}

private final class MockWindowMutator: WindowMutating {
    var receivedFrames: [CGRect] = []

    func setFrame(for element: AXUIElement, frame: CGRect) -> Bool {
        receivedFrames.append(frame)
        return true
    }
}
