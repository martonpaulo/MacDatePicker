import Foundation

/// Runs work later on the main run loop. A view takes one, so a test stands in for the time
/// instead of waiting for it.
struct PickerScheduler {
    /// Stops the work that was scheduled.
    typealias Cancel = @MainActor () -> Void

    /// Calls `work` once after `delay` seconds, then again every `interval` seconds when one is
    /// given, until the returned closure is called.
    var schedule: (_ delay: TimeInterval, _ interval: TimeInterval?, _ work: @escaping @MainActor () -> Void) -> Cancel

    /// The run loop's own timer, in the common modes, so it also fires while a control is tracked.
    static let timer = PickerScheduler { delay, interval, work in
        let timer = Timer(
            fire: Date(timeIntervalSinceNow: delay), interval: interval ?? 0, repeats: interval != nil
        ) { _ in MainActor.assumeIsolated { work() } }
        RunLoop.main.add(timer, forMode: .common)
        return { timer.invalidate() }
    }
}
