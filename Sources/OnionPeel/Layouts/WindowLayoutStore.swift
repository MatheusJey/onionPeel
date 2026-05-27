import Foundation

enum SnapshotKind {
    case manual
    case autoSave

    var fileName: String {
        switch self {
        case .manual:
            return "manual-layout.json"
        case .autoSave:
            return "autosave-layout.json"
        }
    }
}

final class WindowLayoutStore {
    private let supportDirectory: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(supportDirectory: URL = AppPaths.supportDirectory) {
        self.supportDirectory = supportDirectory
        encoder = JSONEncoder()
        decoder = JSONDecoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
    }

    func save(snapshot: LayoutSnapshot, kind: SnapshotKind) throws {
        try ensureDirectoryExists()
        let data = try encoder.encode(snapshot)
        try data.write(to: fileURL(for: kind), options: .atomic)
    }

    func load(kind: SnapshotKind) throws -> LayoutSnapshot? {
        let url = fileURL(for: kind)
        guard FileManager.default.fileExists(atPath: url.path) else {
            return nil
        }
        let data = try Data(contentsOf: url)
        return try decoder.decode(LayoutSnapshot.self, from: data)
    }

    func supportDirectoryURL() -> URL {
        supportDirectory
    }

    private func fileURL(for kind: SnapshotKind) -> URL {
        supportDirectory.appendingPathComponent(kind.fileName)
    }

    private func ensureDirectoryExists() throws {
        try FileManager.default.createDirectory(
            at: supportDirectory,
            withIntermediateDirectories: true
        )
    }
}

enum AppPaths {
    static let supportDirectory: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        return base.appendingPathComponent("OnionPeel")
    }()
}
