import AppKit
import Foundation

final class DisplayWatcher {
    private var observer: NSObjectProtocol?

    func start(onChange: @escaping () -> Void) {
        stop()
        observer = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { _ in
            onChange()
        }
    }

    func stop() {
        guard let observer else {
            return
        }
        NotificationCenter.default.removeObserver(observer)
        self.observer = nil
    }

    deinit {
        stop()
    }
}
