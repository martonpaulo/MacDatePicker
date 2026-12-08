import Foundation

/// The years and months a picker can jump to from its month title, and the year-and-month value of
/// `UIDatePicker.Mode.yearAndMonth`, both extensions that are off by default.
///
/// Years and months come from the calendar, not from counting: a Hebrew leap year has 13 months, an
/// Ethiopic year always has 13, a Chinese leap month has its own entry, and a Japanese year that
/// changes era is two entries, one for each era. Every name comes from Foundation. The lists are
/// made when a person opens them, never on each step of a drag, so they may format.
package enum MonthYearJump {
    /// One year as the calendar numbers it, with the first instant that a jump to it shows.
    package struct Year: Equatable, Hashable, Sendable {
        package let era: Int
        package let year: Int
        /// The year's first allowed instant.
        package let start: Date
        /// The year in the locale's digits, with its era where the calendar names eras by reign.
        package let label: String
    }

    /// One month as the calendar numbers it.
    package struct Month: Equatable, Hashable, Sendable {
        package let month: Int
        package let isLeapMonth: Bool
        /// The month's first allowed instant.
        package let start: Date
        /// The month's standalone name in the locale.
        package let label: String
    }

    /// How many years before and after the shown one a list offers when the allowed range does not
    /// end sooner. The native control has no such list, so the number is the package's own: it
    /// keeps the menu short, and the year field with its stepper reaches every year.
    package static let yearsEachSide = 100

    /// The years around the year of `date` that hold an allowed instant, oldest first.
    package static func years(
        around date: Date,
        allowed: ClosedRange<Date>? = nil,
        calendar: Calendar,
        locale: Locale
    ) -> [Year] {
        let formatter = DateFormatter.picker(calendar: calendar, locale: locale)
        formatter.setLocalizedDateFormatFromTemplate(namesEras(calendar) ? "Gy" : "y")
        guard let shown = yearInterval(for: SelectionRules.clamp(date, to: allowed), calendar: calendar) else {
            return []
        }
        func year(_ interval: DateInterval) -> Year? {
            guard let start = firstAllowed(in: interval, allowed: allowed) else { return nil }
            return Year(
                era: calendar.component(.era, from: start), year: calendar.component(.year, from: start),
                start: start, label: formatter.string(from: start))
        }
        var before: [Year] = []
        var after: [Year] = []
        var earlier = shown
        var later = shown
        for _ in 0..<yearsEachSide {
            if let interval = yearInterval(for: earlier.start.addingTimeInterval(-1), calendar: calendar),
                let found = year(interval)
            {
                before.append(found)
                earlier = interval
            }
            if let interval = yearInterval(for: later.end, calendar: calendar), let found = year(interval) {
                after.append(found)
                later = interval
            }
        }
        return before.reversed() + [year(shown)].compactMap(\.self) + after
    }

    /// The months of the year of `date` that hold an allowed instant, in the calendar's order.
    package static func months(
        inYearOf date: Date,
        allowed: ClosedRange<Date>? = nil,
        calendar: Calendar,
        locale: Locale
    ) -> [Month] {
        let formatter = DateFormatter.picker(calendar: calendar, locale: locale)
        formatter.setLocalizedDateFormatFromTemplate("LLLL")
        return monthIntervals(inYearOf: date, calendar: calendar).compactMap { month in
            firstAllowed(in: month, allowed: allowed).map { first in
                Month(
                    month: calendar.component(.month, from: month.start),
                    isLeapMonth: calendar.isInLeapMonth(month.start),
                    start: first,
                    label: formatter.string(from: month.start))
            }
        }
    }

    /// Every month of the year of `date`, as the calendar divides it.
    static func monthIntervals(inYearOf date: Date, calendar: Calendar) -> [DateInterval] {
        guard let year = yearInterval(for: date, calendar: calendar) else { return [] }
        var months: [DateInterval] = []
        var start = year.start
        while start < year.end, let month = calendar.dateInterval(of: .month, for: start) {
            months.append(month)
            start = month.end
        }
        return months
    }

    /// The year that holds `date`, ended by a change of era, so the year of an era's start is a year
    /// of its own. Foundation gives the Japanese year of 2019 as one year from January.
    static func yearInterval(for date: Date, calendar: Calendar) -> DateInterval? {
        guard let year = calendar.dateInterval(of: .year, for: date) else { return nil }
        guard let era = calendar.dateInterval(of: .era, for: date) else { return year }
        let start = max(year.start, era.start)
        return DateInterval(start: start, end: max(start, min(year.end, era.end)))
    }

    /// The first instant of an interval that lies in the allowed range, or `nil` when none does.
    /// The interval's end is the start of the next one, so it is excluded.
    private static func firstAllowed(in interval: DateInterval, allowed: ClosedRange<Date>?) -> Date? {
        guard let allowed else { return interval.start }
        guard interval.start <= allowed.upperBound, interval.end > allowed.lowerBound else { return nil }
        return max(interval.start, allowed.lowerBound)
    }

    /// Whether the calendar's years restart with each era, so a year needs its era to be read.
    private static func namesEras(_ calendar: Calendar) -> Bool {
        calendar.identifier == .japanese
    }
}

/// A month of a year with no day, as `UIDatePicker.Mode.yearAndMonth` selects.
///
/// Changing the year keeps the month, and changing the month keeps the year; the result is then
/// kept inside the allowed range, as the arrows of the month grid are.
package struct YearMonth: Equatable, Hashable, Sendable {
    /// The month's first instant, or the first allowed instant when the month starts before the
    /// allowed range.
    package let start: Date

    /// The month that holds `date`, or the nearest allowed month.
    package init(containing date: Date, allowed: ClosedRange<Date>? = nil, calendar: Calendar) {
        let month = MonthNavigation.month(showing: date, allowed: allowed, calendar: calendar)
        start = SelectionRules.clamp(month, to: allowed)
    }

    /// The same month in another year. A month the year lacks (a Hebrew leap month in a common
    /// year, a Chinese leap month in most years) becomes the next month that year has, or its
    /// last.
    package func setting(year: MonthYearJump.Year, allowed: ClosedRange<Date>? = nil, calendar: Calendar) -> Self {
        let wanted = calendar.component(.month, from: start)
        let isLeap = calendar.isInLeapMonth(start)
        let months = MonthYearJump.monthIntervals(inYearOf: year.start, calendar: calendar).map(\.start)
        let number = { calendar.component(.month, from: $0) }
        let match =
            months.first { number($0) == wanted && calendar.isInLeapMonth($0) == isLeap }
            ?? months.first { number($0) == wanted } ?? months.first { number($0) > wanted } ?? months.last
        return Self(containing: match ?? year.start, allowed: allowed, calendar: calendar)
    }

    /// Another month of the same year, from the list of `MonthYearJump.months`.
    package func setting(month: MonthYearJump.Month, allowed: ClosedRange<Date>? = nil, calendar: Calendar) -> Self {
        Self(containing: month.start, allowed: allowed, calendar: calendar)
    }
}
