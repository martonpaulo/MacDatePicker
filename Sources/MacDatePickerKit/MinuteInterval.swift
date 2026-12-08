import Foundation

/// The step between the minutes a picker offers, as `UIDatePicker.minuteInterval`, and the rounding
/// of a date to it, as `roundsToMinuteInterval`.
///
/// An interval must divide an hour evenly and lie from 1 to 30 minutes; any other value gives the
/// default of 1, as on iOS. With the default, nothing is rounded and every minute is offered, so a
/// picker without the extension behaves as the native macOS one.
package struct MinuteInterval: Equatable, Hashable, Sendable {
    package static let minutesPerHour = 60
    /// One minute: every minute is allowed, the native macOS behaviour.
    package static let standard = Self(validated: 1)
    /// The largest interval `UIDatePicker` accepts.
    package static let largest = 30

    /// The interval in minutes, always a divisor of 60 from 1 to 30.
    package let minutes: Int

    /// An interval of `minutes`, or the default of 1 when `minutes` does not divide 60 or lies
    /// outside 1 to 30.
    package init(_ minutes: Int) {
        let valid = (1...Self.largest).contains(minutes) && Self.minutesPerHour % minutes == 0
        self.init(validated: valid ? minutes : Self.standard.minutes)
    }

    private init(validated minutes: Int) { self.minutes = minutes }

    /// The minutes of an hour this interval allows, from 0.
    package var allowedMinutes: [Int] { Array(stride(from: 0, to: Self.minutesPerHour, by: minutes)) }

    /// The date moved to the nearest allowed minute of its hour, with no seconds, when `rounds` is on.
    ///
    /// A date halfway between two allowed minutes goes to the later one, and a date past the last
    /// allowed minute of its hour can go to the next hour. With the default interval, or with
    /// `rounds` off (as `roundsToMinuteInterval = false`), the date is returned unchanged. The
    /// calendar gives the hour, so its time zone decides where an hour starts.
    package func rounding(_ date: Date, rounds: Bool = true, calendar: Calendar) -> Date {
        guard rounds, self != .standard, let hour = calendar.dateInterval(of: .hour, for: date) else { return date }
        let step = Double(minutes) * Self.secondsPerMinute
        let steps = (date.timeIntervalSince(hour.start) / step).rounded(.toNearestOrAwayFromZero)
        return hour.start.addingTimeInterval(steps * step)
    }

    /// The allowed minute after or before `minute`, inside one hour: after the last allowed minute
    /// comes 0, as on a stepper and on a clock hand. A minute between two allowed ones moves to the
    /// nearer allowed one in the step's direction.
    package func stepping(_ minute: Int, _ step: DateFieldSegments.Step) -> Int {
        let floor = minute - Self.wrapped(minute) % minutes
        let base = step == .down && floor != minute ? floor + minutes : floor
        return Self.wrapped(base + step.rawValue * minutes)
    }

    /// The allowed minute nearest to a position on the minute scale, such as where a dragged clock
    /// hand points. 59.6 with an interval of 5 gives 0, the top of the next hour.
    package func nearest(toMinute position: Double) -> Int {
        let steps = (position / Double(minutes)).rounded(.toNearestOrAwayFromZero)
        return Self.wrapped(Int(steps) * minutes)
    }

    private static let secondsPerMinute = 60.0

    private static func wrapped(_ minute: Int) -> Int {
        (minute % minutesPerHour + minutesPerHour) % minutesPerHour
    }
}
