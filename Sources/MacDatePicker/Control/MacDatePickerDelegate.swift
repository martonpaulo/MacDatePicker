import AppKit

/// Checks each change of the value, as `NSDatePickerCellDelegate` does for the native control.
public protocol MacDatePickerDelegate: AnyObject {
    /// Called before a change takes effect, whether the person made it or code set it. The proposed values already lie inside
    /// the control's `minDate` and `maxDate`; a delegate that changes them keeps them there.
    func datePicker(
        _ datePicker: MacDatePickerControl,
        validateProposedDateValue proposedDateValue: inout Date,
        timeInterval proposedTimeInterval: inout TimeInterval
    )
}
