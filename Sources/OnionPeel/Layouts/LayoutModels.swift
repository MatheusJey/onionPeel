import CoreGraphics
import Foundation

struct RectRecord: Codable, Hashable {
    let x: Double
    let y: Double
    let width: Double
    let height: Double

    init(rect: CGRect) {
        x = rect.origin.x
        y = rect.origin.y
        width = rect.size.width
        height = rect.size.height
    }

    var cgRect: CGRect {
        CGRect(x: x, y: y, width: width, height: height)
    }
}

struct ScreenRecord: Codable, Hashable {
    let id: String
    let name: String
    let frame: RectRecord
}

struct WindowRecord: Codable, Hashable {
    let appName: String
    let bundleIdentifier: String?
    let pid: Int32
    let title: String
    let screenName: String
    let x: Double
    let y: Double
    let width: Double
    let height: Double

    var frame: CGRect {
        CGRect(x: x, y: y, width: width, height: height)
    }

    init(
        appName: String,
        bundleIdentifier: String?,
        pid: Int32,
        title: String,
        screenName: String,
        frame: CGRect
    ) {
        self.appName = appName
        self.bundleIdentifier = bundleIdentifier
        self.pid = pid
        self.title = title
        self.screenName = screenName
        x = frame.origin.x
        y = frame.origin.y
        width = frame.size.width
        height = frame.size.height
    }
}

struct LayoutSnapshot: Codable {
    let version: Int
    let savedAt: Date
    let screenSignature: String
    let screens: [ScreenRecord]
    let windows: [WindowRecord]

    init(
        version: Int = 1,
        savedAt: Date,
        screenSignature: String,
        screens: [ScreenRecord],
        windows: [WindowRecord]
    ) {
        self.version = version
        self.savedAt = savedAt
        self.screenSignature = screenSignature
        self.screens = screens
        self.windows = windows
    }
}

struct RestoreResult: Equatable {
    let matched: Int
    let restored: Int
    let skipped: Int
    let failed: Int
}
