import AppKit

/// Where a text style places its field and its stepper: beside each other, as the native number
/// field with arrows in a window, or the stepper inside the field's box, as the same native field
/// in a grouped form (#188).
struct TextStyleLayout {
    /// The size the two parts take with no room to spare, or the size given, when it is larger.
    let size: CGSize
    /// The field as it is drawn, with its outline.
    let field: CGRect
    /// The stepper, or `nil` in a style that has none.
    let stepper: CGRect?
    /// The part a layout lines up: the field without its outline, which a native text field draws
    /// outside its frame, and the stepper.
    let aligned: CGRect

    /// - Parameters:
    ///   - fieldSize: The size of the field drawn around its text.
    ///   - outline: How far the field draws its outline outside the part a layout lines up.
    ///   - bounds: The room of the control, or `nil` for the fitting size. The field takes the
    ///     width to spare, and the parts stay centred in the height.
    init(
        fieldSize: CGSize, outline: CGFloat, stepperSize: CGSize?, stepperStandsInField: Bool, isRightToLeft: Bool,
        in bounds: CGSize? = nil
    ) {
        let cell = stepperSize.map { $0.width + FieldMetrics.stepperGap } ?? 0
        let outlineAfterStepper = stepperSize == nil || stepperStandsInField ? outline : 0
        let fitted = CGSize(
            width: fieldSize.width - outline + cell + outlineAfterStepper,
            height: max(fieldSize.height, stepperSize?.height ?? 0))
        let size = bounds ?? fitted
        let afterText = cell + outlineAfterStepper - outline
        let fieldWidth = stepperStandsInField ? size.width : size.width - afterText

        /// A part from the leading edge, centred in the height on a whole point.
        func place(_ part: CGSize, at leading: CGFloat) -> CGRect {
            CGRect(
                x: isRightToLeft ? size.width - leading - part.width : leading,
                y: ((size.height - part.height) / 2).rounded(.up), width: part.width, height: part.height)
        }
        let field = place(CGSize(width: max(fieldWidth, 0), height: fieldSize.height), at: 0)
        let stepper = stepperSize.map { place($0, at: size.width - outlineAfterStepper - $0.width) }
        let framed = field.insetBy(dx: outline, dy: outline)
        self.size = size
        self.field = field
        self.stepper = stepper
        aligned = stepper.map(framed.union) ?? framed
    }

    /// From the edges of the control to the part a layout lines up.
    var alignmentInsets: NSEdgeInsets {
        NSEdgeInsets(
            top: aligned.minY, left: aligned.minX, bottom: size.height - aligned.maxY, right: size.width - aligned.maxX)
    }
}
