import Foundation

final class AutoSaveScheduler {
    private var timer: Timer?

    func update(interval: AutoSaveInterval, action: @escaping () -> Void) {
        timer?.invalidate()
        timer = nil

        guard let seconds = interval.seconds else {
            return
        }

        timer = Timer.scheduledTimer(withTimeInterval: seconds, repeats: true) { _ in
            action()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }
}
