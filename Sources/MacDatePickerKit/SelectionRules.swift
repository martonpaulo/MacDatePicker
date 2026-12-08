import Foundation

/// The rules that keep a selection inside the allowed dates, as `NSDatePicker` keeps its
/// `dateValue` between `minDate` and `maxDate`, and that turn a range of days into the native
/// pair of a start date and a time interval.
package enum SelectionRules {
    /// A selection as `NSDatePicker` stores it: `dateValue` is the start, and `timeInterval` the
    /// seconds from it to the end. A single date has a time interval of zero.
    package struct RangeSelection: Equatable, Sendable {
        package let dateValue: Date
        package let timeInterval: TimeInterval

        /// The selected instants, from `dateValue` to `dateValue + timeInterval`.
        package var range: ClosedRange<Date> { dateValue...dateValue.addingTimeInterval(timeInterval) }
    }

    /// The allowed dates for the native pair `minDate` and `maxDate`, or `nil` when neither is set.
    ///
    /// A missing bound is open on that side. When `minDate` is later than `maxDate`, the minimum
    /// wins and the range holds that one instant, so a clamped date never lies before `minDate`.
    package static func allowedDates(minDate: Date?, maxDate: Date?) -> ClosedRange<Date>? {
        switch (minDate, maxDate) {
        case (nil, nil): nil
        case (let lower?, nil): lower...Date.distantFuture
        case (nil, let upper?): Date.distantPast...upper
        case (let lower?, let upper?): lower...max(lower, upper)
        }
    }

    /// The date moved to the nearest allowed instant. A date already allowed is unchanged.
    package static func clamp(_ date: Date, to allowed: ClosedRange<Date>?) -> Date {
        guard let allowed else { return date }
        return min(max(date, allowed.lowerBound), allowed.upperBound)
    }

    /// The selection that a start date and a time interval describe, with both ends inside the
    /// allowed dates. A negative interval selects the same instants as its positive mirror, with
    /// the start moved to the earlier end, because a selection always runs forward.
    package static func range(
        dateValue: Date,
        timeInterval: TimeInterval,
        allowed: ClosedRange<Date>? = nil
    ) -> RangeSelection {
        let other = dateValue.addingTimeInterval(timeInterval)
        let start = clamp(min(dateValue, other), to: allowed)
        let end = clamp(max(dateValue, other), to: allowed)
        return RangeSelection(dateValue: start, timeInterval: end.timeIntervalSince(start))
    }

    /// The selection from the day first chosen (the anchor) to another day, in either direction.
    ///
    /// Both ends are the first instant of their day, so a single day has a time interval of zero,
    /// and the days are those of the calendar and its time zone.
    package static func extend(
        from anchor: Date,
        to day: Date,
        allowed: ClosedRange<Date>? = nil,
        calendar: Calendar
    ) -> RangeSelection {
        let first = calendar.startOfDay(for: anchor)
        let last = calendar.startOfDay(for: day)
        return range(dateValue: first, timeInterval: last.timeIntervalSince(first), allowed: allowed)
    }
}
