import AppKit
import MacDatePickerKit

extension ClockView {
    private static let minutesPerHour = PickerPrimitive.Turn.minutes
    private static let hoursPerHalfDay = ClockFace.hourCount

    // MARK: Pointer

    override func mouseDown(with event: NSEvent) {
        guard isEnabled else { return }
        window?.makeFirstResponder(self)
        let point = convert(event.locationInWindow, from: nil)
        if dayPeriodRect.contains(point) {
            toggleDayPeriod()
            return
        }
        isDraggingHand = false
        guard let hand = hand(at: point) else { return }
        activeHand = hand
        isDraggingHand = true
    }

    override func mouseDragged(with event: NSEvent) {
        guard isEnabled, isDraggingHand else { return }
        moveActiveHand(to: convert(event.locationInWindow, from: nil))
    }

    override func mouseUp(with event: NSEvent) {
        isDraggingHand = false
    }

    /// The hand under a point, or `nil` on the empty face. As on the native clock, only a hand
    /// that is taken and dragged changes the time; a click on the face changes nothing.
    func hand(at point: CGPoint) -> Hand? {
        let hour = distance(from: point, toHand: ClockMetrics.hourHand, angle: face.hourAngle)
        let minute = distance(from: point, toHand: ClockMetrics.minuteHand, angle: face.minuteAngle)
        guard min(hour, minute) <= ClockMetrics.handGrabDistance else { return nil }
        // When the hands overlap, as at 12:00, a point on the hour hand takes the hour hand: the
        // minute hand is still taken past the hour hand's tip (#59).
        return hour <= minute ? .hour : .minute
    }

    private func distance(from point: CGPoint, toHand hand: ClockMetrics.Hand, angle: Double) -> CGFloat {
        let tip = self.point(atAngle: angle, distance: hand.length)
        let along = CGPoint(x: tip.x - center.x, y: tip.y - center.y)
        let toPoint = CGPoint(x: point.x - center.x, y: point.y - center.y)
        let part = max(0, min(1, (toPoint.x * along.x + toPoint.y * along.y) / (hand.length * hand.length)))
        return hypot(toPoint.x - along.x * part, toPoint.y - along.y * part)
    }

    /// Turns the active hand to point at a place on the face. The other parts of the time stay.
    func moveActiveHand(to point: CGPoint) {
        let turn = angle(of: point) / PickerPrimitive.Turn.full
        var time = model.calendar.dateComponents([.hour, .minute], from: model.date)
        switch activeHand {
        case .minute:
            time.minute = model.minuteInterval.nearest(toMinute: turn * Double(Self.minutesPerHour))
        case .hour:
            let onFace = Int((turn * Double(Self.hoursPerHalfDay)).rounded()) % Self.hoursPerHalfDay
            let isAfternoon = (time.hour ?? 0) >= Self.hoursPerHalfDay
            time.hour = onFace + (isAfternoon ? Self.hoursPerHalfDay : 0)
        }
        setTime(hour: time.hour, minute: time.minute)
    }

    // MARK: Keyboard

    override func keyDown(with event: NSEvent) {
        interpretKeyEvents([event])
    }

    // The native clock has no key for the time. Up and Down step the active hand, and Left and
    // Right choose the hand, so the time can be set without a pointer.
    override func moveUp(_ sender: Any?) { step(by: 1) }
    override func moveDown(_ sender: Any?) { step(by: -1) }
    override func moveLeft(_ sender: Any?) { activeHand = .hour }
    override func moveRight(_ sender: Any?) { activeHand = .minute }

    /// Moves the time by one unit of the active hand. Minutes carry into the hour, and with a
    /// minute interval they move to the next minute it allows.
    func step(by amount: Int) {
        guard isEnabled else { return }
        let unit: Calendar.Component = activeHand == .hour ? .hour : .minute
        var value = amount
        if activeHand == .minute, model.minuteInterval != .standard {
            let minute = model.calendar.component(.minute, from: model.date)
            let target = model.minuteInterval.stepping(minute, amount > 0 ? .up : .down)
            let wraps = amount > 0 ? target <= minute : target >= minute
            value = target - minute + (wraps ? amount.signum() * Self.minutesPerHour : 0)
        }
        guard let moved = model.calendar.date(byAdding: unit, value: value, to: model.date) else { return }
        commit(moved)
    }

    func toggleDayPeriod() {
        guard isEnabled else { return }
        let hour = model.calendar.component(.hour, from: model.date)
        let offset = hour >= Self.hoursPerHalfDay ? -Self.hoursPerHalfDay : Self.hoursPerHalfDay
        guard let moved = model.calendar.date(byAdding: .hour, value: offset, to: model.date) else { return }
        commit(moved)
    }

    // MARK: Changes

    private func setTime(hour: Int?, minute: Int?) {
        var parts = model.calendar.dateComponents([.year, .month, .day, .second, .nanosecond], from: model.date)
        parts.hour = hour
        parts.minute = minute
        guard let moved = model.calendar.date(from: parts) else { return }
        commit(moved)
    }

    /// Takes a new time when it is allowed and tells the owner of the view.
    private func commit(_ date: Date) {
        guard model.allowed?.contains(date) ?? true, date != model.date else { return }
        model.date = date
        onChange?(date)
    }
}
