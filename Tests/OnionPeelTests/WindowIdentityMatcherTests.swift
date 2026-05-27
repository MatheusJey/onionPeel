import CoreGraphics
import Foundation
import Testing
@testable import OnionPeel

struct WindowIdentityMatcherTests {
    private let matcher = WindowIdentityMatcher()

    @Test("Exact bundle + title match")
    func exactMatch() {
        let saved = [
            makeWindow(app: "Safari", bundle: "com.apple.Safari", title: "Docs", pid: 1),
        ]
        let current = [
            makeWindow(app: "Safari", bundle: "com.apple.Safari", title: "Docs", pid: 2),
        ]

        let result = matcher.match(saved: saved, current: current)

        #expect(result.matches == [WindowMatch(savedIndex: 0, currentIndex: 0)])
        #expect(result.skippedSavedIndices.isEmpty)
    }

    @Test("Fallback to app name + title when bundle id unavailable")
    func appAndTitleFallback() {
        let saved = [
            makeWindow(app: "Terminal", bundle: nil, title: "zsh", pid: 1),
        ]
        let current = [
            makeWindow(app: "Terminal", bundle: "com.apple.Terminal", title: "zsh", pid: 2),
        ]

        let result = matcher.match(saved: saved, current: current)

        #expect(result.matches == [WindowMatch(savedIndex: 0, currentIndex: 0)])
    }

    @Test("Single candidate app fallback")
    func singleCandidateAppFallback() {
        let saved = [
            makeWindow(app: "Xcode", bundle: "com.apple.dt.Xcode", title: "Old Title", pid: 1),
        ]
        let current = [
            makeWindow(app: "Xcode", bundle: "com.apple.dt.Xcode", title: "Renamed Title", pid: 2),
        ]

        let result = matcher.match(saved: saved, current: current)

        #expect(result.matches == [WindowMatch(savedIndex: 0, currentIndex: 0)])
    }

    @Test("Ambiguous fallback is skipped")
    func ambiguousFallbackSkipped() {
        let saved = [
            makeWindow(app: "Chrome", bundle: "com.google.Chrome", title: "Changed", pid: 1),
        ]
        let current = [
            makeWindow(app: "Chrome", bundle: "com.google.Chrome", title: "One", pid: 2),
            makeWindow(app: "Chrome", bundle: "com.google.Chrome", title: "Two", pid: 3),
        ]

        let result = matcher.match(saved: saved, current: current)

        #expect(result.matches.isEmpty)
        #expect(result.skippedSavedIndices == [0])
    }

    @Test("Matching is deterministic regardless of input order")
    func deterministicOutput() {
        let saved = [
            makeWindow(app: "Mail", bundle: "com.apple.mail", title: "Inbox", pid: 1),
            makeWindow(app: "Safari", bundle: "com.apple.Safari", title: "Docs", pid: 2),
        ]
        let currentA = [
            makeWindow(app: "Safari", bundle: "com.apple.Safari", title: "Docs", pid: 9),
            makeWindow(app: "Mail", bundle: "com.apple.mail", title: "Inbox", pid: 8),
        ]
        let currentB = Array(currentA.reversed())

        let resultA = matcher.match(saved: saved, current: currentA)
        let resultB = matcher.match(saved: saved, current: currentB)

        let mappedA = Set(resultA.matches.map { "\($0.savedIndex)|\(currentA[$0.currentIndex].title)" })
        let mappedB = Set(resultB.matches.map { "\($0.savedIndex)|\(currentB[$0.currentIndex].title)" })

        #expect(mappedA == mappedB)
        #expect(resultA.skippedSavedIndices == resultB.skippedSavedIndices)
    }

    @Test("A current window is assigned at most once")
    func avoidsDoubleAssignment() {
        let saved = [
            makeWindow(app: "Slack", bundle: "com.tinyspeck.slackmacgap", title: "Slack", pid: 1),
            makeWindow(app: "Slack", bundle: "com.tinyspeck.slackmacgap", title: "Slack", pid: 2),
        ]
        let current = [
            makeWindow(app: "Slack", bundle: "com.tinyspeck.slackmacgap", title: "Slack", pid: 3),
        ]

        let result = matcher.match(saved: saved, current: current)

        #expect(result.matches.count == 1)
        #expect(result.skippedSavedIndices.count == 1)
    }

    private func makeWindow(
        app: String,
        bundle: String?,
        title: String,
        pid: Int32
    ) -> WindowRecord {
        WindowRecord(
            appName: app,
            bundleIdentifier: bundle,
            pid: pid,
            title: title,
            screenName: "Display",
            frame: CGRect(x: 0, y: 0, width: 100, height: 100)
        )
    }
}
