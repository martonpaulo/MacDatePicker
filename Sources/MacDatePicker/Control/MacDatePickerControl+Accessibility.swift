import AppKit

/// The control as assistive technology meets it when it walks from the window down.
///
/// `NSControl` answers for its cell, and this control has none, so without these answers the walk
/// stops at the control and reaches no day, no segment and no stepper
/// (https://github.com/martonpaulo/MacDatePicker/issues/24). The native control answers as one
/// date and time area whose value is the date; this one does the same and puts its parts under it.
extension MacDatePickerControl {
    /// The role of the native date picker, which AppKit has no constant for.
    private static let dateTimeArea = NSAccessibility.Role(rawValue: "AXDateTimeArea")

    public override func isAccessibilityElement() -> Bool { true }

    public override func accessibilityRole() -> NSAccessibility.Role? { Self.dateTimeArea }

    /// The date, as the native area gives it, or nothing while an optional date is absent. In
    /// the `duration` kind it is the seconds.
    public override func accessibilityValue() -> Any? {
        if selectionKind == .duration { return duration }
        return selectionKind == .optionalDate ? selectedDate : dateValue
    }

    public override func isAccessibilityEnabled() -> Bool { isEnabled }

    /// The parts the style shows, in the order they are drawn: the month and the clock, or the
    /// field and its stepper.
    public override func accessibilityChildren() -> [Any]? {
        NSAccessibility.unignoredChildren(from: [graphical, field, stepper].filter { !$0.isHidden })
    }
}
