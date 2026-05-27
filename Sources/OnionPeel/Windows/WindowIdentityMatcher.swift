import Foundation

struct WindowMatch: Equatable {
    let savedIndex: Int
    let currentIndex: Int
}

struct WindowMatchResult: Equatable {
    let matches: [WindowMatch]
    let skippedSavedIndices: [Int]
}

struct WindowIdentityMatcher {
    func match(saved: [WindowRecord], current: [WindowRecord]) -> WindowMatchResult {
        let orderedSaved = saved.enumerated().sorted {
            sortKey(for: $0.element) < sortKey(for: $1.element)
        }

        var usedCurrentIndices = Set<Int>()
        var matches: [WindowMatch] = []
        var skipped: [Int] = []

        for (savedIndex, savedWindow) in orderedSaved {
            let unmatched = current.enumerated().filter { !usedCurrentIndices.contains($0.offset) }

            if let exact = uniqueMatch(
                from: unmatched,
                where: { candidate in
                    guard
                        let bundleIdentifier = savedWindow.bundleIdentifier,
                        !bundleIdentifier.isEmpty,
                        !savedWindow.title.isEmpty
                    else {
                        return false
                    }
                    return candidate.bundleIdentifier == bundleIdentifier && candidate.title == savedWindow.title
                }
            ) {
                usedCurrentIndices.insert(exact)
                matches.append(WindowMatch(savedIndex: savedIndex, currentIndex: exact))
                continue
            }

            if let appTitle = uniqueMatch(
                from: unmatched,
                where: { candidate in
                    !savedWindow.title.isEmpty &&
                        candidate.appName == savedWindow.appName &&
                        candidate.title == savedWindow.title
                }
            ) {
                usedCurrentIndices.insert(appTitle)
                matches.append(WindowMatch(savedIndex: savedIndex, currentIndex: appTitle))
                continue
            }

            let fallbackCandidates = unmatched.filter { candidate in
                if let bundleIdentifier = savedWindow.bundleIdentifier, !bundleIdentifier.isEmpty {
                    return candidate.element.bundleIdentifier == bundleIdentifier
                }
                return candidate.element.appName == savedWindow.appName
            }

            if fallbackCandidates.count == 1, let only = fallbackCandidates.first {
                usedCurrentIndices.insert(only.offset)
                matches.append(WindowMatch(savedIndex: savedIndex, currentIndex: only.offset))
            } else {
                skipped.append(savedIndex)
            }
        }

        return WindowMatchResult(
            matches: matches.sorted { $0.savedIndex < $1.savedIndex },
            skippedSavedIndices: skipped.sorted()
        )
    }

    private func uniqueMatch(
        from candidates: [EnumeratedSequence<[WindowRecord]>.Element],
        where predicate: (WindowRecord) -> Bool
    ) -> Int? {
        let matched = candidates.filter { predicate($0.element) }
        guard matched.count == 1, let candidate = matched.first else {
            return nil
        }
        return candidate.offset
    }

    private func sortKey(for window: WindowRecord) -> String {
        [
            window.bundleIdentifier ?? "",
            window.appName,
            window.title,
            String(window.pid),
            String(window.x),
            String(window.y),
        ].joined(separator: "|")
    }
}
