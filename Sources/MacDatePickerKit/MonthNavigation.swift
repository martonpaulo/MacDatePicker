import Foundation

/// The months the month grid can move to from the month it shows.
///
/// A month is reachable when at least one of its instants is allowed, so the arrows stop at the
/// first and last allowed months. Months come from the calendar, so a 13-month year (the Hebrew
/// leap year, the Ethiopic year) and a change of Japanese era are steps like any other.
package struct MonthNavigation: Equatable, Sendable {
    /// The first instant of the displayed month.
    package let displayed: Date
    /// The first instant of the month before, or `nil` when no date in it is allowed.
    package let previous: Date?
    /// The first instant of the month after, or `nil` when no date in it is allowed.
    package let next: Date?

    /// - Parameters:
    ///   - month: Any instant inside the displayed month.
    ///   - allowed: The allowed instants. `nil` allows every date.
    package init(displaying month: Date, allowed: ClosedRange<Date>? = nil, calendar: Calendar) {
        let displayed = calendar.dateInterval(of: .month, for: month)?.start ?? month
        self.displayed = displayed
        previous = Self.month(byAdding: -1, to: displayed, allowed: allowed, calendar: calendar)
        next = Self.month(byAdding: 1, to: displayed, allowed: allowed, calendar: calendar)
    }

    /// The first instant of the month to show for a date, such as today or the selection: the
    /// date's own month, or the nearest allowed month when that month holds no allowed date.
    package static func month(showing date: Date, allowed: ClosedRange<Date>? = nil, calendar: Calendar) -> Date {
        let shown = SelectionRules.clamp(date, to: allowed)
        return calendar.dateInterval(of: .month, for: shown)?.start ?? shown
    }

    private static func month(
        byAdding offset: Int,
        to start: Date,
        allowed: ClosedRange<Date>?,
        calendar: Calendar
    ) -> Date? {
        guard let moved = calendar.date(byAdding: .month, value: offset, to: start),
            let interval = calendar.dateInterval(of: .month, for: moved)
        else { return nil }
        guard let allowed else { return interval.start }
        // The interval's end is the first instant of the month after it, so it is excluded.
        let overlaps = interval.start <= allowed.upperBound && interval.end > allowed.lowerBound
        return overlaps ? interval.start : nil
    }
}
