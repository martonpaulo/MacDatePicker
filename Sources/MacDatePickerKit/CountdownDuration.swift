import Foundation

/// A length of time from 0 to 23 hours 59 minutes, as `UIDatePicker.countDownDuration`, shown as
/// hours and minutes. An extension, off by default.
///
/// The value is in seconds, as on iOS, and always a whole number of minutes on the minute
/// interval, so the hours and minutes the field shows are the whole value.
package struct CountdownDuration: Equatable, Hashable, Sendable {
    package static let minutesPerHour = MinuteInterval.minutesPerHour
    package static let hoursPerDay = 24
    package static let secondsPerMinute = 60
    /// 23 hours 59 minutes, the most `UIDatePicker` accepts.
    package static let longest: TimeInterval = Double((hoursPerDay * minutesPerHour - 1) * secondsPerMinute)

    /// The duration in seconds.
    package let seconds: TimeInterval
    package let interval: MinuteInterval

    /// A duration of `seconds`, kept from 0 to 23 hours 59 minutes and moved down to a whole
    /// minute on the interval. The default, as on iOS, is 0, and a value that is not a number gives it.
    package init(seconds: TimeInterval = 0, interval: MinuteInterval = .standard) {
        let clamped = seconds.isNaN ? 0 : min(max(seconds, 0), Self.longest)
        let step = Double(interval.minutes * Self.secondsPerMinute)
        self.seconds = (clamped / step).rounded(.down) * step
        self.interval = interval
    }

    package var hours: Int { totalMinutes / Self.minutesPerHour }
    package var minutes: Int { totalMinutes % Self.minutesPerHour }

    /// The duration with the hour stepped, wrapping from 23 to 0 and the minutes kept.
    package func stepping(hours step: DateFieldSegments.Step) -> Self {
        let hour = ((hours + step.rawValue) % Self.hoursPerDay + Self.hoursPerDay) % Self.hoursPerDay
        return setting(hours: hour, minutes: minutes)
    }

    /// The duration with the minutes stepped to the next allowed minute, wrapping inside the hour
    /// with the hours kept, as the minute segment of a time field.
    package func stepping(minutes step: DateFieldSegments.Step) -> Self {
        setting(hours: hours, minutes: interval.stepping(minutes, step))
    }

    private var totalMinutes: Int { Int(seconds) / Self.secondsPerMinute }

    private func setting(hours: Int, minutes: Int) -> Self {
        Self(seconds: Double((hours * Self.minutesPerHour + minutes) * Self.secondsPerMinute), interval: interval)
    }
}
