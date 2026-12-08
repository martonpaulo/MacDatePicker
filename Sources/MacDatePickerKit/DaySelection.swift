import Foundation

/// The day selections of the iOS calendar controls, each an extension that is off by default.
///
/// A day is held as date components (era, year, month, day and, for a leap month, `isLeapMonth`),
/// as `UICalendarView` and SwiftUI's `MultiDatePicker` hold it, so a selection does not move when
/// the time zone changes. Each kind gives the instants `MonthGrid` draws as selected.
package enum DaySelection {
    /// The components that name one day of a calendar.
    package static let dayUnits: Set<Calendar.Component> = [.era, .year, .month, .day]

    /// The components of the day an instant lies in, in the calendar and its time zone.
    package static func day(of date: Date, calendar: Calendar) -> DateComponents {
        var day = calendar.dateComponents(dayUnits, from: date)
        // Only a leap month carries the flag, so a day of an ordinary month equals the components
        // an app writes without it. Foundation on Linux fills the flag with the month.
        day.isLeapMonth = calendar.isInLeapMonth(date) ? true : nil
        return day
    }

    /// The day that `components` name, in the one form the selections keep: only the era, year,
    /// month, day and leap month count, and the calendar fills a missing era.
    ///
    /// `DateComponents` that are equal can hash differently: `Calendar.dateComponents(_:from:)`
    /// sets `isLeapMonth` to `false`, and components written by hand leave it `nil`. A set of
    /// days therefore holds this form alone.
    package static func day(named components: DateComponents, calendar: Calendar) -> DateComponents? {
        var named = DateComponents()
        named.era = components.era
        named.year = components.year
        named.month = components.month
        named.day = components.day
        named.isLeapMonth = components.isLeapMonth
        return calendar.date(from: named).map { day(of: $0, calendar: calendar) }
    }

    /// Several separate days, as `UICalendarSelectionMultiDate` and `MultiDatePicker` hold them,
    /// picked as the rows of a Mac list are.
    package struct Days: Equatable, Sendable {
        /// How a press picks a day, by the Mac list convention: a plain click selects only that
        /// day, Command with a click adds or removes it, and Shift with a click adds every day
        /// from the last picked day to it.
        package enum Pick: Sendable {
            case only
            case toggle
            case extend
        }

        /// The most days one Shift-click adds: a year, so a far anchor cannot ask the app's rule
        /// about thousands of days.
        package static let longestExtension = 366

        package private(set) var days: Set<DateComponents>

        package init() { days = [] }

        /// Keeps each given day in the form of `DaySelection.day(of:calendar:)`, so a day is found
        /// whatever else its components carry. Components that name no day are left out.
        package init(_ given: Set<DateComponents>, calendar: Calendar) {
            days = Set(given.compactMap { DaySelection.day(named: $0, calendar: calendar) })
        }

        /// Picks the day of `date`.
        /// - Parameters:
        ///   - anchor: The day picked last. Shift extends from it only while it is selected.
        ///   - canSelect: Whether a day between the two can be selected; a refused day is left out.
        package mutating func pick(
            _ date: Date, _ pick: Pick, from anchor: Date? = nil, calendar: Calendar,
            canSelect: (Date) -> Bool = { _ in true }
        ) {
            switch pick {
            case .only: days = [DaySelection.day(of: date, calendar: calendar)]
            case .toggle: toggle(date, calendar: calendar)
            case .extend:
                days.insert(DaySelection.day(of: date, calendar: calendar))
                guard let anchor, contains(anchor, calendar: calendar) else { return }
                var day = calendar.startOfDay(for: min(anchor, date))
                for _ in 0..<Self.longestExtension where day <= max(anchor, date) {
                    if canSelect(day) { days.insert(DaySelection.day(of: day, calendar: calendar)) }
                    day = calendar.date(byAdding: .day, value: 1, to: day) ?? .distantFuture
                }
            }
        }

        /// Adds the day of `date`, or removes it when it is already selected.
        package mutating func toggle(_ date: Date, calendar: Calendar) {
            let day = DaySelection.day(of: date, calendar: calendar)
            if days.remove(day) == nil { days.insert(day) }
        }

        package func contains(_ date: Date, calendar: Calendar) -> Bool {
            days.contains(DaySelection.day(of: date, calendar: calendar))
        }
    }

    /// One day that can be absent, as `UICalendarSelectionSingleDate.selectedDate`: a press selects
    /// a day, and only `clear()` leaves no day selected.
    package struct OptionalDay: Equatable, Sendable {
        package private(set) var day: DateComponents?

        package init(_ day: DateComponents? = nil) { self.day = day }

        package mutating func select(_ date: Date, calendar: Calendar) {
            day = DaySelection.day(of: date, calendar: calendar)
        }

        package mutating func clear() { day = nil }

        /// The selected day as `MonthGrid` takes it, or `nil` when no day is selected or the
        /// components name no day of the calendar.
        package func range(calendar: Calendar) -> ClosedRange<Date>? {
            day.flatMap { calendar.date(from: $0) }.map { calendar.startOfDay(for: $0) }.map { $0...$0 }
        }
    }

    /// A whole week, as `UICalendarSelectionWeekOfYear`: a press on any day selects its week.
    ///
    /// The week is named by `weekOfYear` and `yearForWeekOfYear`, and its days start at the
    /// calendar's `firstWeekday` and follow its `minimumDaysInFirstWeek`, so the same day lies in
    /// different weeks for an American and an ISO 8601 calendar.
    package struct Week: Equatable, Hashable, Sendable {
        package let weekOfYear: Int
        package let yearForWeekOfYear: Int

        package init(weekOfYear: Int, yearForWeekOfYear: Int) {
            self.weekOfYear = weekOfYear
            self.yearForWeekOfYear = yearForWeekOfYear
        }

        /// The week that holds the day of `date`.
        package init(containing date: Date, calendar: Calendar) {
            self.init(
                weekOfYear: calendar.component(.weekOfYear, from: date),
                yearForWeekOfYear: calendar.component(.yearForWeekOfYear, from: date))
        }

        /// The first instant of each day of the week, from the calendar's first weekday, or none
        /// when the calendar has no such week.
        package func days(calendar: Calendar) -> [Date] {
            var parts = DateComponents()
            parts.weekOfYear = weekOfYear
            parts.yearForWeekOfYear = yearForWeekOfYear
            parts.weekday = calendar.firstWeekday
            guard let first = calendar.date(from: parts).map({ calendar.startOfDay(for: $0) }),
                let week = calendar.dateInterval(of: .weekOfYear, for: first)
            else { return [] }
            return (0..<MonthGrid.daysPerWeek).compactMap {
                calendar.date(byAdding: .day, value: $0, to: week.start)
            }
        }

        /// The week as `MonthGrid` takes it: from its first day to its last.
        package func range(calendar: Calendar) -> ClosedRange<Date>? {
            let days = days(calendar: calendar)
            guard let first = days.first, let last = days.last else { return nil }
            return first...last
        }
    }
}

extension Calendar {
    /// Whether `date` lies in a leap month, such as a Chinese leap month.
    func isInLeapMonth(_ date: Date) -> Bool {
        dateComponents([.isLeapMonth], from: date).isLeapMonth == true
    }
}
