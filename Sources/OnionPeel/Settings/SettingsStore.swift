import Foundation

enum AutoSaveInterval: Int, Codable, CaseIterable {
    case off = 0
    case seconds10 = 10
    case seconds30 = 30
    case seconds60 = 60
    case minutes5 = 300

    var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .seconds10:
            return "10 seconds"
        case .seconds30:
            return "30 seconds"
        case .seconds60:
            return "60 seconds"
        case .minutes5:
            return "5 minutes"
        }
    }

    var seconds: TimeInterval? {
        rawValue > 0 ? TimeInterval(rawValue) : nil
    }
}

struct AppSettings: Codable, Equatable {
    let autoSaveInterval: AutoSaveInterval
    let restoreOnDisplayChange: Bool
    let restoreDelaySeconds: TimeInterval
    let minimumDisplayCount: Int

    static let `default` = AppSettings(
        autoSaveInterval: .seconds30,
        restoreOnDisplayChange: true,
        restoreDelaySeconds: 3,
        minimumDisplayCount: 2
    )

    func withAutoSaveInterval(_ interval: AutoSaveInterval) -> AppSettings {
        AppSettings(
            autoSaveInterval: interval,
            restoreOnDisplayChange: restoreOnDisplayChange,
            restoreDelaySeconds: restoreDelaySeconds,
            minimumDisplayCount: minimumDisplayCount
        )
    }

    func withRestoreOnDisplayChange(_ enabled: Bool) -> AppSettings {
        AppSettings(
            autoSaveInterval: autoSaveInterval,
            restoreOnDisplayChange: enabled,
            restoreDelaySeconds: restoreDelaySeconds,
            minimumDisplayCount: minimumDisplayCount
        )
    }
}

final class SettingsStore {
    private let fileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(fileURL: URL = AppPaths.supportDirectory.appendingPathComponent("settings.json")) {
        self.fileURL = fileURL
        encoder = JSONEncoder()
        decoder = JSONDecoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    }

    func load() -> AppSettings {
        guard
            let data = try? Data(contentsOf: fileURL),
            let settings = try? decoder.decode(AppSettings.self, from: data)
        else {
            return .default
        }
        return settings
    }

    func save(_ settings: AppSettings) throws {
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let data = try encoder.encode(settings)
        try data.write(to: fileURL, options: .atomic)
    }
}
