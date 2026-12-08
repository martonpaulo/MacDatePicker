import Foundation

/// The analogue clock of the graphical style for one instant: the angles of its hands, its twelve
/// hour numerals and its AM/PM symbol.
///
/// Angles are in degrees, clockwise from twelve o'clock. The hour and minute hands move between
/// marks, as on a wall clock; the second hand jumps by whole seconds. Every numeral and symbol
/// comes from Foundation for the given calendar and locale.
package struct ClockFace: Equatable, Sendable {
    package static let hourCount = 12

    package let hourAngle: Double
    package let minuteAngle: Double
    /// The second hand's angle, or `nil` when the clock shows no seconds.
    package let secondAngle: Double?
    /// The hour numerals clockwise from the top: twelve, then one to eleven, in the locale's digits.
    package let hourNumerals: [String]
    /// The AM or PM symbol for the instant, or `nil` when the locale uses a 24-hour clock.
    package let dayPeriodSymbol: String?

    package init(date: Date, showsSeconds: Bool, calendar: Calendar, locale: Locale, timeZone: TimeZone) {
        var calendar = calendar
        calendar.locale = locale
        calendar.timeZone = timeZone
        let formatter = DateFormatter.picker(calendar: calendar, locale: locale)

        let time = calendar.dateComponents([.hour, .minute, .second], from: date)
        let second = Double(time.second ?? 0)
        let minute = Double(time.minute ?? 0) + second / Self.secondsPerMinute
        let hour = Double((time.hour ?? 0) % Self.hourCount) + minute / Self.secondsPerMinute
        hourAngle = hour / Double(Self.hourCount) * Self.degreesPerTurn
        minuteAngle = minute / Self.secondsPerMinute * Self.degreesPerTurn
        secondAngle = showsSeconds ? second / Self.secondsPerMinute * Self.degreesPerTurn : nil

        formatter.setLocalizedDateFormatFromTemplate("j")
        let twelveHour = DateFormatter.usesTwelveHourClock(formatter.dateFormat)
        formatter.dateFormat = "a"
        dayPeriodSymbol = twelveHour ? formatter.string(from: date) : nil

        // The numerals are hours of one fixed day in UTC, which has no daylight-saving gap.
        formatter.timeZone = .gmt
        formatter.dateFormat = "h"
        hourNumerals = (0..<Self.hourCount).map { hour in
            formatter.string(from: Date(timeIntervalSinceReferenceDate: Double(hour) * Self.secondsPerHour))
        }
    }

    private static let degreesPerTurn = 360.0
    /// Sixty seconds in a minute and sixty minutes in an hour.
    private static let secondsPerMinute = 60.0
    private static let secondsPerHour = secondsPerMinute * secondsPerMinute
}
