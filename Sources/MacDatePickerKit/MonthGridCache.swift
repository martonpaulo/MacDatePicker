import Foundation

/// Keeps the months a picker has shown, so going back to one formats nothing again. A view holds
/// one cache and asks it for every grid.
package final class MonthGridCache {
    private struct Setting: Equatable {
        let today: Date
        let allowed: ClosedRange<Date>?
        let calendar: Calendar
        let locale: Locale
    }

    /// Two years of months: more than a person pages through, and a few kilobytes each.
    private static let limit = 24

    private var setting: Setting?
    private var months: [Date: MonthGrid] = [:]

    package init() {}

    /// The grid of a month with a selection. Only a month not yet shown, or a new calendar,
    /// locale, today or allowed range, formats words and digits.
    package func grid(
        displaying month: Date,
        selection: ClosedRange<Date>?,
        today: Date,
        allowed: ClosedRange<Date>?,
        calendar: Calendar,
        locale: Locale
    ) -> MonthGrid {
        let wanted = Setting(
            today: calendar.startOfDay(for: today), allowed: allowed, calendar: calendar, locale: locale)
        if wanted != setting || months.count >= Self.limit {
            months.removeAll(keepingCapacity: true)
            setting = wanted
        }
        let start = calendar.dateInterval(of: .month, for: month)?.start ?? month
        if let kept = months[start] { return kept.selecting(selection, calendar: calendar) }
        let made = MonthGrid(
            displaying: month, selection: nil, today: today, allowed: allowed, calendar: calendar, locale: locale)
        months[start] = made
        return made.selecting(selection, calendar: calendar)
    }
}
