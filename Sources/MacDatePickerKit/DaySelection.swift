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

    /// Several separate days, as `UICalendarSelectionMultiDate` and `MultiDatePicker`: a press on a
    /// day adds it, and a press on a selected day removes it.
    package struct Days: Equatable, Sendable {
        package private(set) var days: Set<DateComponents>

        package init(_ days: Set<DateComponents> = []) { self.days = days }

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
