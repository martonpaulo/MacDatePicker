import MacDatePickerKit

/// What the control selects: the native selection, or one that the iOS calendar has and
/// `NSDatePicker.Mode` lacks. Every case but `native` is an extension.
nonisolated public enum MacDatePickerSelectionKind: Hashable, Sendable {
    /// One date or a range of dates, as `datePickerMode` says. The default.
    case native
    /// One date that can be absent, as `UICalendarSelectionSingleDate`. The value is
    /// `MacDatePickerControl.selectedDate`. The text styles show it too, with a placeholder when
    /// it is absent, which neither native control does.
    case optionalDate
    /// Several separate days, as `UICalendarSelectionMultiDate` and SwiftUI's `MultiDatePicker`.
    /// The value is `MacDatePickerControl.selectedDates`.
    case multipleDates
    /// A whole week, as `UICalendarSelectionWeekOfYear`. The value is
    /// `MacDatePickerControl.selectedWeekOfYear`.
    case weekOfYear
    /// A length of time in hours, minutes and seconds, which neither native control has on the
    /// Mac. The value is `MacDatePickerControl.duration`, and every style shows it as the field,
    /// with the stepper unless the style is the plain text field.
    case duration
}

/// The state of the selection kinds, as the control gives it to the month and reads it back after
/// a change the person made.
struct SelectionExtension: Equatable {
    var kind = MacDatePickerSelectionKind.native
    /// The days of the `multipleDates` kind.
    var days = DaySelection.Days()
    /// Whether the `optionalDate` kind has no date.
    var isEmpty = false
}
