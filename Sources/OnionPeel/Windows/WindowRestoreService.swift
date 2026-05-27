import AppKit
import Foundation

final class WindowRestoreService {
    private let matcher: WindowIdentityMatcher
    private let mutator: WindowMutating

    init(
        matcher: WindowIdentityMatcher = WindowIdentityMatcher(),
        mutator: WindowMutating = AXWindowMutator()
    ) {
        self.matcher = matcher
        self.mutator = mutator
    }

    func restore(snapshot: LayoutSnapshot, discoveredWindows: [DiscoveredWindow]) -> RestoreResult {
        let currentRecords = discoveredWindows.map(\.record)
        let matched = matcher.match(saved: snapshot.windows, current: currentRecords)

        let availableScreensByName = Dictionary(uniqueKeysWithValues: NSScreen.screens.map { ($0.localizedName, $0.frame) })
        let savedScreensByName = Dictionary(uniqueKeysWithValues: snapshot.screens.map { ($0.name, $0.frame.cgRect) })

        var restored = 0
        var failed = 0
        let skipped = matched.skippedSavedIndices.count

        for pair in matched.matches {
            let saved = snapshot.windows[pair.savedIndex]
            let targetFrame: CGRect

            if saved.screenName.isEmpty {
                targetFrame = saved.frame
            } else {
                if
                    let currentScreenFrame = availableScreensByName[saved.screenName],
                    let savedScreenFrame = savedScreensByName[saved.screenName]
                {
                    let xOffset = saved.frame.origin.x - savedScreenFrame.origin.x
                    let yOffset = saved.frame.origin.y - savedScreenFrame.origin.y
                    targetFrame = CGRect(
                        x: currentScreenFrame.origin.x + xOffset,
                        y: currentScreenFrame.origin.y + yOffset,
                        width: saved.frame.size.width,
                        height: saved.frame.size.height
                    )
                } else {
                    // Fallback to raw AX coordinates when screen matching is unavailable.
                    targetFrame = saved.frame
                }
            }

            let discovered = discoveredWindows[pair.currentIndex]
            if mutator.setFrame(for: discovered.element, frame: targetFrame) {
                restored += 1
            } else {
                failed += 1
            }
        }

        return RestoreResult(
            matched: matched.matches.count,
            restored: restored,
            skipped: skipped,
            failed: failed
        )
    }
}
