import AppKit

/// Checks each change the person attempts, as `NSDatePickerCellDelegate` does for the native control.
public protocol MacDatePickerDelegate: AnyObject {
    /// Called before a change the person makes takes effect. The proposed values already lie inside
    /// the control's `minDate` and `maxDate`; a delegate that changes them keeps them there.
    func datePicker(
        _ datePicker: MacDatePickerControl,
        validateProposedDateValue proposedDateValue: inout Date,
        timeInterval proposedTimeInterval: inout TimeInterval
    )
}
