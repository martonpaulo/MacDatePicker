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

    /// Whether the displayed month is the one that holds a date, so a control that leads to that
    /// date's month has nothing to do (#189).
    package func shows(_ date: Date, calendar: Calendar) -> Bool {
        calendar.dateInterval(of: .month, for: date)?.start == displayed
    }

    /// The first instant of the month to show for a date, such as today or the selection: the
    /// date's own month, or the nearest allowed month when that month holds no allowed date.
    package static func month(showing date: Date, allowed: ClosedRange<Date>? = nil, calendar: Calendar) -> Date {
        let shown = SelectionRules.clamp(date, to: allowed)
        return calendar.dateInterval(of: .month, for: shown)?.start ?? shown
    }

    /// The month that holds a date as `UICalendarView.visibleDateComponents` reads it: the era,
    /// the year and the month, with the calendar.
    package static func visibleDateComponents(of month: Date, calendar: Calendar) -> DateComponents {
        var components = calendar.dateComponents([.era, .year, .month], from: month)
        components.calendar = calendar
        return components
    }

    /// The first instant of the month that `components` name, or the nearest allowed month, as a
    /// visible month is set; `nil` when they name no year and month.
    ///
    /// Components with no calendar, or with one of the same kind, name a month by their era,
    /// year, month and `isLeapMonth`, and a day in them is ignored. Components of another calendar
    /// are converted through the date they name: 7 Tevet 5787 gives December 2026.
    package static func month(
        named components: DateComponents, allowed: ClosedRange<Date>? = nil, calendar: Calendar
    ) -> Date? {
        guard components.year != nil, components.month != nil else { return nil }
        let source = components.calendar ?? calendar
        var named = components
        named.calendar = nil
        if source.identifier == calendar.identifier {
            named = DateComponents(era: components.era, year: components.year, month: components.month, day: 1)
            // A Chinese leap month has the number of the month before it: only the flag tells them apart.
            named.isLeapMonth = components.isLeapMonth
        }
        var reading = source
        reading.timeZone = components.timeZone ?? calendar.timeZone
        guard let date = reading.date(from: named) else { return nil }
        return month(showing: date, allowed: allowed, calendar: calendar)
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
