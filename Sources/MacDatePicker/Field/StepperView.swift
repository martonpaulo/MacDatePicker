import AppKit
import MacDatePickerKit

/// The two arrows beside the field of the text styles. A press steps once and repeats while it is
/// held; the owner decides what a step changes.
final class StepperView: PickerPartView {
    /// The control size, which sets the stepper's size as natively.
    var controlSize: NSControl.ControlSize = .regular {
        didSet {
            guard controlSize != oldValue else { return }
            // The arrows are kept at the size they were drawn with.
            forgetDrawnText()
            invalidateIntrinsicContentSize()
            needsDisplay = true
        }
    }

    /// Whether the stepper draws its ground. Inside the field's box the box is the ground.
    var drawsGround = true {
        didSet { if drawsGround != oldValue { needsDisplay = true } }
    }

    /// The arrows are quiet in a window that is not key.
    override var followsKeyWindow: Bool { true }

    override var isEnabled: Bool {
        didSet { if !isEnabled { release() } }
    }

    /// Called once per step: on a press, and again for each repeat while the press is held.
    var onStep: ((DateFieldStep) -> Void)?
    /// Runs the repeats of a held press.
    var scheduler = PickerScheduler.timer

    /// The arrow under a press.
    private(set) var pressed: DateFieldStep? {
        didSet { if pressed != oldValue { needsDisplay = true } }
    }
    private var stopRepeating: PickerScheduler.Cancel?
    /// The presses so far, so that the steps of one held press are told apart from the next.
    private(set) var pressCount = 0

    init() {
        super.init(frame: .zero)
        setAccessibilityElement(true)
        setAccessibilityRole(.incrementor)
        setFrameSize(intrinsicContentSize)
    }

    override var intrinsicContentSize: NSSize { PickerStyle.Stepper.size(for: controlSize) }

    // MARK: Geometry

    /// The half of the stepper of one arrow: up above, down below.
    func rect(of step: DateFieldStep) -> CGRect {
        let half = bounds.height / 2
        return CGRect(x: 0, y: step == .up ? 0 : half, width: bounds.width, height: half)
    }

    func step(at point: CGPoint) -> DateFieldStep? {
        [DateFieldStep.up, .down].first { rect(of: $0).contains(point) }
    }

    // MARK: Pointer

    override func mouseDown(with event: NSEvent) {
        if let step = step(at: convert(event.locationInWindow, from: nil)) { press(step) }
    }

    /// The press ends when the pointer leaves the arrow.
    override func mouseDragged(with event: NSEvent) {
        if step(at: convert(event.locationInWindow, from: nil)) != pressed { release() }
    }

    override func mouseUp(with event: NSEvent) {
        release()
    }

    /// A view leaving its window gets no `mouseUp`, so a press held while the stepper is removed
    /// ends here and repeats no more (#62).
    override func viewWillMove(toWindow newWindow: NSWindow?) {
        super.viewWillMove(toWindow: newWindow)
        if newWindow == nil { release() }
    }

    /// One step now, then one per repeat, at the system's key repeat pace, until `release()`.
    func press(_ step: DateFieldStep) {
        guard isEnabled else { return }
        release()
        pressCount += 1
        pressed = step
        onStep?(step)
        stopRepeating = scheduler.schedule(NSEvent.keyRepeatDelay, NSEvent.keyRepeatInterval) { [weak self] in
            self?.onStep?(step)
        }
    }

    func release() {
        stopRepeating?()
        stopRepeating = nil
        pressed = nil
    }

    // MARK: Drawing

    /// As the native stepper of macOS 27: a grey ground with no outline, a hairline between the
    /// two halves, and arrows in the text colour, quiet in a window that is not key (#40, #188).
    override func draw(_ dirtyRect: NSRect) {
        let radius = PickerStyle.Radius.field(for: controlSize)
        let surface = NSBezierPath(roundedRect: bounds, xRadius: radius, yRadius: radius)
        if drawsGround {
            PickerStyle.Color.stepperGround.setFill()
            surface.fill()
        }
        // The hairline is the first line of the lower half, and the arrows are centred around it.
        let inset = FieldMetrics.stepperDividerInset
        PickerStyle.Color.outline.setFill()
        backingAlignedRect(
            CGRect(
                x: inset, y: bounds.midY, width: bounds.width - inset * 2,
                height: PickerStyle.Stroke.outline),
            options: .alignAllEdgesNearest
        ).fill()
        if let pressed {
            NSGraphicsContext.saveGraphicsState()
            surface.addClip()
            PickerStyle.Color.pressed(highContrast: increasesContrast).setFill()
            rect(of: pressed).fill()
            NSGraphicsContext.restoreGraphicsState()
        }
        // A view in no window is drawn for a picture, as natively with the arrows of a key window.
        let color = PickerStyle.Color.stepperGlyph(inKeyWindow: window?.isKeyWindow ?? true)
        for step in [DateFieldStep.up, .down] {
            let rect = rect(of: step)
            draw(
                symbol: step.symbolName, configuration: PickerStyle.Font.stepperGlyph(for: controlSize),
                color: color, centeredAt: CGPoint(x: rect.midX, y: rect.midY + PickerStyle.Stroke.outlineInset))
        }
    }

    // MARK: Accessibility

    override func isAccessibilityEnabled() -> Bool { isEnabled }

    override func accessibilityPerformIncrement() -> Bool { perform(.up) }
    override func accessibilityPerformDecrement() -> Bool { perform(.down) }

    private func perform(_ step: DateFieldStep) -> Bool {
        guard isEnabled, let onStep else { return false }
        onStep(step)
        return true
    }
}
