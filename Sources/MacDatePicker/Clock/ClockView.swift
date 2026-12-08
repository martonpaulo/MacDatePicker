import AppKit
import MacDatePickerKit

/// The analogue clock of the graphical style: the time half of the control.
final class ClockView: PickerPartView {
    /// What the view shows. Setting it redraws the clock.
    struct Model: Equatable {
        var date: Date
        var showsSeconds = false
        var allowed: ClosedRange<Date>?
        var calendar: Calendar
        var locale: Locale
        /// The minutes the minute hand stops at. The default is every minute, as natively.
        var minuteInterval = MinuteInterval.standard
    }

    /// The hand a press or a key moves.
    enum Hand: Equatable {
        case hour
        case minute
    }

    var model: Model {
        didSet { if model != oldValue { reload(previous: oldValue) } }
    }

    var isEnabled = true {
        didSet { updateDimming() }
    }

    /// Whether the view dims itself when disabled. A parent that dims the whole control turns it off.
    var dimsWhenDisabled = true {
        didSet { updateDimming() }
    }

    private func updateDimming() {
        dim(!isEnabled && dimsWhenDisabled)
    }

    /// Whether the view draws its own face and outline.
    var isBezeled = true {
        didSet { needsDisplay = true }
    }

    /// Called when the person changes the time.
    var onChange: ((Date) -> Void)?

    private(set) var face: ClockFace
    /// The hand that the pointer drags, and that the arrow keys move.
    var activeHand = Hand.minute {
        didSet { noteFocusRingMaskChanged() }
    }

    /// The hour, the minute and the half of the day for assistive technology, made when first
    /// asked for and kept, so a step keeps the element VoiceOver is on (#59).
    var accessibilityParts: [ClockAccessibilityElement] = []

    /// Whether the pointer holds a hand.
    var isDraggingHand = false
    /// The hands taken so far, so that the steps of one drag are told apart from the next.
    var dragCount = 0

    init(model: Model) {
        self.model = model
        face = Self.face(for: model)
        super.init(frame: CGRect(origin: .zero, size: ClockMetrics.size))
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
    }

    override var intrinsicContentSize: NSSize { ClockMetrics.size }
    override var acceptsFirstResponder: Bool { isEnabled }

    private static func face(for model: Model) -> ClockFace {
        ClockFace(
            date: model.date,
            showsSeconds: model.showsSeconds,
            calendar: model.calendar,
            locale: model.locale,
            timeZone: model.calendar.timeZone
        )
    }

    private func reload(previous: Model) {
        // Another time on the same clock keeps its numerals and symbols: only the hands move.
        var sameClock = previous
        sameClock.date = model.date
        if sameClock == model {
            let moved = face.showing(model.date, calendar: model.calendar)
            // Another day at the same time draws the same face, so nothing is drawn again (#61).
            guard moved != face else { return }
            face = moved
        } else {
            face = Self.face(for: model)
            forgetDrawnText()
            // Another locale or calendar names the parts again.
            accessibilityParts = []
        }
        needsDisplay = true
        noteFocusRingMaskChanged()
    }

    // MARK: Geometry

    var center: CGPoint { CGPoint(x: bounds.midX, y: bounds.midY) }

    /// The point at a distance from the centre, at an angle in degrees clockwise from twelve.
    func point(atAngle degrees: Double, distance: CGFloat) -> CGPoint {
        let radians = degrees * .pi / PickerPrimitive.Turn.half
        return CGPoint(x: center.x + distance * sin(radians), y: center.y - distance * cos(radians))
    }

    /// The angle of a point, in degrees clockwise from twelve, from 0 up to 360.
    func angle(of point: CGPoint) -> Double {
        let degrees = atan2(point.x - center.x, center.y - point.y) * PickerPrimitive.Turn.half / .pi
        return degrees < 0 ? degrees + PickerPrimitive.Turn.full : degrees
    }

    var dayPeriodRect: CGRect {
        let size = ClockMetrics.dayPeriodHitSize
        return CGRect(
            x: center.x - size.width / 2,
            y: center.y + ClockMetrics.dayPeriodOffset - size.height / 2,
            width: size.width,
            height: size.height
        )
    }

    // MARK: Focus ring

    private var activeHandTip: CGRect {
        let hand = activeHand == .hour ? ClockMetrics.hourHand : ClockMetrics.minuteHand
        let angle = activeHand == .hour ? face.hourAngle : face.minuteAngle
        let tip = point(atAngle: angle, distance: hand.length)
        return CGRect(x: tip.x - hand.width, y: tip.y - hand.width, width: hand.width * 2, height: hand.width * 2)
    }

    override func drawFocusRingMask() {
        NSBezierPath(ovalIn: activeHandTip).fill()
    }

    override var focusRingMaskBounds: NSRect { activeHandTip }
}
