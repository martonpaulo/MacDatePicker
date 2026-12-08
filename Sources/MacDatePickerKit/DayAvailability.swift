import Foundation

/// Which days a person can select: the allowed range joined with a rule that refuses single days,
/// as `UICalendarView`'s `canSelectDate` delegate methods. The rule is an extension, off by
/// default, so only the allowed range decides, as in the native macOS control.
package struct DayAvailability: Sendable {
    /// Moves of the keyboard in the month grid.
    package enum Move: Sendable {
        case dayBackward
        case dayForward
        case weekBackward
        case weekForward

        /// The days the move goes forward, negative for a move backward.
        package var days: Int {
            switch self {
            case .dayBackward: -1
            case .dayForward: 1
            case .weekBackward: -MonthGrid.daysPerWeek
            case .weekForward: MonthGrid.daysPerWeek
            }
        }
    }

    /// The allowed instants. `nil` allows every date.
    package let allowed: ClosedRange<Date>?
    /// Called with the first instant of a day; `false` refuses the day. `nil` refuses none.
    package let canSelect: (@Sendable (Date) -> Bool)?

    package init(allowed: ClosedRange<Date>? = nil, canSelect: (@Sendable (Date) -> Bool)? = nil) {
        self.allowed = allowed
        self.canSelect = canSelect
    }

    /// The days whose first instant lies in the allowed range: a day is allowed when any instant
    /// of it is, so `minDate` in the afternoon still allows its own day.
    package static func allowedDays(_ allowed: ClosedRange<Date>?, calendar: Calendar) -> ClosedRange<Date>? {
        allowed.map { calendar.startOfDay(for: $0.lowerBound)...$0.upperBound }
    }

    /// Whether the day of `date` can be selected: inside the allowed days and not refused.
    package func isSelectable(_ date: Date, calendar: Calendar) -> Bool {
        let day = calendar.startOfDay(for: date)
        guard Self.allowedDays(allowed, calendar: calendar)?.contains(day) ?? true else { return false }
        return canSelect?(day) ?? true
    }

    /// The date an arrow key moves to: the nearest selectable day in the move's direction, at the
    /// same time of day, or `nil` when none lies before the end of the allowed range, so the
    /// selection stays, as the native control does on `maxDate`. On the day of `minDate` or
    /// `maxDate` a time outside the allowed range moves to the limit, so an arrow reaches that day.
    ///
    /// Without an allowed range the search stops after `searchLimit` moves, so a rule that refuses
    /// every day cannot loop forever.
    package func moving(_ date: Date, _ move: Move, calendar: Calendar) -> Date? {
        let days = Self.allowedDays(allowed, calendar: calendar)
        var candidate = date
        for _ in 0..<Self.searchLimit {
            guard let next = calendar.date(byAdding: .day, value: move.days, to: candidate) else { return nil }
            let day = calendar.startOfDay(for: next)
            if let days, !days.contains(day) { return nil }
            if canSelect?(day) ?? true { return SelectionRules.clamp(next, to: allowed) }
            candidate = next
        }
        return nil
    }

    /// Ten years of days or weeks: further than any refused stretch a calendar app needs.
    private static let searchLimit = 3_653
}
