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

    /// A day at the wall-clock time of another date, as the month keeps the time of day of its
    /// selection when a day is picked. The time is set, not added, so a day of a daylight-saving
    /// change keeps the hour: 14:30 stays 14:30 on the day the clocks move. A time the day lacks
    /// moves forward, as Foundation does.
    package static func date(on day: Date, atTimeOf time: Date, calendar: Calendar) -> Date {
        var parts = calendar.dateComponents([.era, .year, .month, .day], from: day)
        let clock = calendar.dateComponents([.hour, .minute, .second, .nanosecond], from: time)
        parts.hour = clock.hour
        parts.minute = clock.minute
        parts.second = clock.second
        parts.nanosecond = clock.nanosecond
        return calendar.date(from: parts) ?? day
    }

    /// Days at the wall-clock time of another date. The end never comes before the start.
    package static func days(_ days: ClosedRange<Date>, atTimeOf time: Date, calendar: Calendar) -> ClosedRange<Date> {
        let lower = date(on: days.lowerBound, atTimeOf: time, calendar: calendar)
        let upper = date(on: days.upperBound, atTimeOf: time, calendar: calendar)
        return lower...max(lower, upper)
    }

    /// A range of days with its end moved by a count of days, as Shift with an arrow does: the
    /// start stays. `nil` when the new end is not allowed or would come before the start, so the
    /// range stays as it is.
    package static func extending(
        _ range: ClosedRange<Date>, byDays days: Int, allowed: ClosedRange<Date>? = nil, calendar: Calendar
    ) -> ClosedRange<Date>? {
        guard let end = calendar.date(byAdding: .day, value: days, to: range.upperBound) else { return nil }
        guard allowed?.contains(end) ?? true, end >= range.lowerBound else { return nil }
        return range.lowerBound...end
    }
}
