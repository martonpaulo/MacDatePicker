import AppKit

/// The base of every view of the control: created in code only, with its origin at the top left.
class PickerPartView: NSView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("The views of MacDatePicker are created in code")
    }

    override var isFlipped: Bool { true }
}

extension NSBezierPath {
    /// Fills the path as a control surface and outlines it with a hairline.
    func drawAsSurface() {
        NSColor.controlBackgroundColor.setFill()
        fill()
        NSColor.separatorColor.setStroke()
        stroke()
    }
}
