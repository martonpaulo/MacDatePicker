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

    /// The AM and PM symbols of the locale, or `nil` when it uses a 24-hour clock.
    private let dayPeriodSymbols: [String]?
    private let showsSeconds: Bool

    package init(date: Date, showsSeconds: Bool, calendar: Calendar, locale: Locale, timeZone: TimeZone) {
        var calendar = calendar
        calendar.locale = locale
        calendar.timeZone = timeZone
        let formatter = DateFormatter.picker(calendar: calendar, locale: locale)

        formatter.setLocalizedDateFormatFromTemplate("j")
        let twelveHour = DateFormatter.usesTwelveHourClock(formatter.dateFormat)
        // The symbols are optional on Apple platforms and not on Linux: an explicit type reads both.
        let morning: String? = formatter.amSymbol
        let afternoon: String? = formatter.pmSymbol
        let symbols = twelveHour ? [morning ?? "", afternoon ?? ""] : nil

        // The numerals are hours of one fixed day in UTC, which has no daylight-saving gap.
        formatter.timeZone = .gmt
        formatter.dateFormat = "h"
        let numerals = (0..<Self.hourCount).map { hour in
            formatter.string(from: Date(timeIntervalSinceReferenceDate: Double(hour) * Self.secondsPerHour))
        }
        self.init(
            date: date, showsSeconds: showsSeconds, hourNumerals: numerals, dayPeriodSymbols: symbols,
            calendar: calendar)
    }

    /// The same clock at another instant. No numeral or symbol is formatted again, so it is cheap
    /// enough to run on every step of a drag. The calendar carries the time zone.
    package func showing(_ date: Date, calendar: Calendar) -> ClockFace {
        ClockFace(
            date: date, showsSeconds: showsSeconds, hourNumerals: hourNumerals,
            dayPeriodSymbols: dayPeriodSymbols, calendar: calendar)
    }

    private init(
        date: Date,
        showsSeconds: Bool,
        hourNumerals: [String],
        dayPeriodSymbols: [String]?,
        calendar: Calendar
    ) {
        let time = calendar.dateComponents([.hour, .minute, .second], from: date)
        let second = Double(time.second ?? 0)
        let minute = Double(time.minute ?? 0) + second / Self.secondsPerMinute
        let hour = Double((time.hour ?? 0) % Self.hourCount) + minute / Self.secondsPerMinute

        hourAngle = hour / Double(Self.hourCount) * Self.degreesPerTurn
        minuteAngle = minute / Self.secondsPerMinute * Self.degreesPerTurn
        secondAngle = showsSeconds ? second / Self.secondsPerMinute * Self.degreesPerTurn : nil
        self.hourNumerals = hourNumerals
        self.dayPeriodSymbols = dayPeriodSymbols
        self.showsSeconds = showsSeconds
        let isAfternoon = (time.hour ?? 0) >= Self.hourCount
        dayPeriodSymbol = dayPeriodSymbols.map { $0[isAfternoon ? 1 : 0] }
    }

    private static let degreesPerTurn = 360.0
    /// Sixty seconds in a minute and sixty minutes in an hour.
    private static let secondsPerMinute = 60.0
    private static let secondsPerHour = secondsPerMinute * secondsPerMinute
}
