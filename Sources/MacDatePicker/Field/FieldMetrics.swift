import AppKit

/// The sizes of the text styles' field and stepper. Each one composes a token; the values were
/// measured on the native control.
enum FieldMetrics {
    static let textInset = PickerStyle.Spacing.fieldInset
    static let cornerRadius = PickerStyle.Radius.field
    static let segmentRadius = PickerStyle.Radius.segment
    static let segmentMarkOutset = PickerStyle.Spacing.segmentMarkOutset
    static let stepperGap = PickerStyle.Spacing.stepperGap
    /// From each side of the stepper to the hairline between its arrows.
    static let stepperDividerInset = PickerPrimitive.Points.pt3
    static let fieldPastStepper = PickerStyle.Spacing.fieldPastStepper
    static let pendingDigitDelay = PickerStyle.Timing.pendingDigit

    /// The height of one line of text: whole points above and below the baseline, as the native
    /// field measures it (16 pt for the 13 pt system font).
    static func lineHeight(of font: NSFont) -> CGFloat {
        font.ascender.rounded(.up) + (-font.descender).rounded(.up) + font.leading.rounded(.up)
    }

    /// The room the stepper takes beside the field: the gap, then the stepper.
    static func stepperCell(for size: NSControl.ControlSize) -> CGSize {
        CGSize(width: PickerStyle.Stepper.cellWidth(for: size), height: PickerStyle.Stepper.controlHeight(for: size))
    }

    /// The size the stepper is drawn with.
    static func stepperSize(for size: NSControl.ControlSize) -> CGSize {
        CGSize(
            width: PickerStyle.Stepper.cellWidth(for: size) - stepperGap, height: PickerStyle.Stepper.height(for: size))
    }
}

/// The arrows of the stepper, as system symbols.
extension DateFieldStep {
    var symbolName: String {
        switch self {
        case .up: "chevron.up"
        case .down: "chevron.down"
        }
    }
}
