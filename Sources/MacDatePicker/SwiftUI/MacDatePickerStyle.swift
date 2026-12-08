import AppKit
import SwiftUI

/// The look of a `MacDatePicker`, with the cases of SwiftUI's `DatePickerStyle` on macOS.
public enum MacDatePickerStyle: Hashable, Sendable {
    /// The default: a field with a stepper, as `DatePicker` shows on macOS.
    case automatic
    /// An editable field.
    case field
    /// An editable field with a stepper that moves the selected part.
    case stepperField
    /// An editable field that shows the calendar in a pop-up for a date part.
    case compact
    /// The calendar, the clock, or both.
    case graphical

    var controlStyle: NSDatePicker.Style {
        switch self {
        case .automatic, .stepperField: .textFieldAndStepper
        case .field, .compact: .textField
        case .graphical: .clockAndCalendar
        }
    }

    var presentsCalendarOverlay: Bool { self == .compact }
}

extension EnvironmentValues {
    @Entry var macDatePickerStyle: MacDatePickerStyle = .automatic
}

extension View {
    /// Sets the look of the `MacDatePicker` views inside this view, as `datePickerStyle(_:)` does
    /// for `DatePicker`.
    public func macDatePickerStyle(_ style: MacDatePickerStyle) -> some View {
        environment(\.macDatePickerStyle, style)
    }
}
