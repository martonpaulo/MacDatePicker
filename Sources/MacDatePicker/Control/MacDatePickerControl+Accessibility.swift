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

    /// In the `duration` kind, the length of time in words of the locale, such as «1 hour, 2
    /// minutes, 3 seconds», from Foundation's `DateComponentsFormatter` (#59).
    public override func accessibilityValueDescription() -> String? {
        guard selectionKind == .duration else { return super.accessibilityValueDescription() }
        let formatter = DateComponentsFormatter()
        var calendar = calendar ?? .current
        calendar.locale = locale ?? calendar.locale ?? .current
        formatter.calendar = calendar
        formatter.unitsStyle = .full
        formatter.allowedUnits = [.hour, .minute, .second]
        return formatter.string(from: duration)
    }

    public override func isAccessibilityEnabled() -> Bool { isEnabled }

    /// The alignment rectangle, as a native control reports it, so the frames of a form's rows
    /// end at one edge (#187).
    public override func accessibilityFrame() -> NSRect {
        let insets = alignmentRectInsets
        let aligned = CGRect(
            x: bounds.minX + insets.left, y: bounds.minY + insets.top,
            width: bounds.width - insets.left - insets.right, height: bounds.height - insets.top - insets.bottom)
        return NSAccessibility.screenRect(fromView: self, rect: aligned)
    }

    /// The parts the style shows, in the order they are drawn: the month and the clock, or the
    /// field and its stepper.
    public override func accessibilityChildren() -> [Any]? {
        let parts: [NSView?] = [madeGraphical, field, stepper]
        return NSAccessibility.unignoredChildren(from: parts.compactMap { $0 }.filter { !$0.isHidden })
    }
}
