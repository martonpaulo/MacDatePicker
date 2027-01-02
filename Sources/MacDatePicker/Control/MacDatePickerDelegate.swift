import AppKit

/// Checks each change of the value, as `NSDatePickerCellDelegate` does for the native control. Its
/// one method is optional, as natively: a delegate that does not implement it keeps every value.
@MainActor public protocol MacDatePickerDelegate: AnyObject {
    /// Called before a change takes effect, whether the person made it or code set it. The proposed values already lie inside
    /// the control's `minDate` and `maxDate`; a delegate that changes them keeps them there.
    func datePicker(
        _ datePicker: MacDatePickerControl,
        validateProposedDateValue proposedDateValue: inout Date,
        timeInterval proposedTimeInterval: inout TimeInterval
    )
}

extension MacDatePickerDelegate {
    /// Keeps the proposed values, as a native delegate that does not implement the optional
    /// method of `NSDatePickerCellDelegate`.
    public func datePicker(
        _ datePicker: MacDatePickerControl,
        validateProposedDateValue proposedDateValue: inout Date,
        timeInterval proposedTimeInterval: inout TimeInterval
    ) {}
}
