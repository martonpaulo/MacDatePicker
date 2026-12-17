import AppKit

/// The places of the text styles' two parts, and the line of text a layout reads from them.
extension MacDatePickerControl {
    /// Without its bezel the field has no box to hold the stepper.
    var fieldHoldsStepper: Bool { stepperStandsInField && isBezeled }

    /// The places of the field and the stepper, at the fitting size or in a room given.
    func textStyleLayout(in bounds: CGSize? = nil) -> TextStyleLayout {
        TextStyleLayout(
            fieldSize: field.intrinsicContentSize, outline: field.outline,
            stepperSize: showsStepper ? stepper.intrinsicContentSize : nil,
            stepperStandsInField: fieldHoldsStepper, isRightToLeft: field.source.isRightToLeft, in: bounds)
    }

    /// The baseline of the text styles' text, from the alignment rectangle's top, so a form and a
    /// stack keep the field on its label's line (#186). The graphical style has none.
    public override var firstBaselineOffsetFromTop: CGFloat {
        guard !isGraphical else { return super.firstBaselineOffsetFromTop }
        let places = textStyleLayout()
        return places.field.minY + field.baselineOffset - places.aligned.minY
    }

    public override var lastBaselineOffsetFromBottom: CGFloat {
        guard !isGraphical else { return super.lastBaselineOffsetFromBottom }
        return textStyleLayout().aligned.height - firstBaselineOffsetFromTop
    }
}
