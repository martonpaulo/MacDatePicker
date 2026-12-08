import MacDatePickerKit

/// One segment of the field of the text styles: the value of
/// `MacDatePickerControl.selectedElement`.
///
/// Neither native control names the segments. A field shows only some of them: those its
/// `datePickerElements`, its calendar, its locale and its `fieldFormat` give.
///
/// The raw value is what key-value observing of `selectedElement` reports, so it never changes:
/// it is each case's place in this list, from 0 for `day` to 8 for `weekday`, and a new case goes
/// at the end. A test of the package lists each one as a literal.
@objc nonisolated public enum MacDatePickerElement: Int, Hashable, Sendable, CaseIterable {
    /// The day of the month.
    case day
    /// The month.
    case month
    /// The year.
    case year
    /// The era, in a calendar that shows it, such as the Japanese one.
    case era
    /// The hour.
    case hour
    /// The minute.
    case minute
    /// The second.
    case second
    /// The AM or PM symbol of a twelve-hour clock.
    case dayPeriod
    /// The name of the day, which only a `fieldFormat` with a weekday shows.
    case weekday

    /// The segment as the date rules name it.
    var part: DateFieldPart {
        switch self {
        case .day: .day
        case .month: .month
        case .year: .year
        case .era: .era
        case .hour: .hour
        case .minute: .minute
        case .second: .second
        case .dayPeriod: .dayPeriod
        case .weekday: .weekday
        }
    }

    init?(_ part: DateFieldPart) {
        guard let element = Self.allCases.first(where: { $0.part == part }) else { return nil }
        self = element
    }
}
