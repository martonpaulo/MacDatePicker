import AppKit

/// The sizes of the text styles' field and stepper. Each one composes a token; the values were
/// measured on the native text field and the native stepper (#188).
enum FieldMetrics {
    static let segmentRadius = PickerStyle.Radius.segment
    static let segmentMarkOutset = PickerStyle.Spacing.segmentMarkOutset
    static let stepperGap = PickerStyle.Spacing.stepperGap
    /// From each side of the stepper to the hairline between its arrows.
    static let stepperDividerInset = PickerPrimitive.Points.pt3
    static let pendingDigitDelay = PickerStyle.Timing.pendingDigit

    /// How far the field draws its outline outside the part a layout lines up, as a native text
    /// field does. A field with no bezel has no such outline.
    static func outline(isBezeled: Bool) -> CGFloat { isBezeled ? PickerStyle.Stroke.outline : 0 }

    /// From the edges of the field, its outline included, to its text.
    static func textInset(isBezeled: Bool) -> CGSize {
        guard isBezeled else { return PickerStyle.Spacing.plainFieldInset }
        let inset = PickerStyle.Spacing.fieldInset
        let outline = outline(isBezeled: true)
        return CGSize(width: inset.width + outline, height: inset.height + outline)
    }

    /// The height of one line of text: whole points above and below the baseline, as the native
    /// field measures it (16 pt for the 13 pt system font).
    static func lineHeight(of font: NSFont) -> CGFloat {
        font.ascender.rounded(.up) + (-font.descender).rounded(.up) + font.leading.rounded(.up)
    }

    /// From the middle of a line of text down to its baseline.
    static func baselineBelowCentre(of font: NSFont) -> CGFloat {
        font.ascender.rounded(.up) - lineHeight(of: font) / 2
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
