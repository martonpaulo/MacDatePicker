import AppKit
import MacDatePickerKit

extension ClockView {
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
        dragCount += 1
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
        let turn = angle(of: point) / ClockMetrics.fullTurn
        let moved = ClockFace.date(
            model.date, turning: activeHand.rule, to: turn, interval: model.minuteInterval, calendar: model.calendar)
        if let moved { commit(moved) }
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
        let moved = ClockFace.date(
            model.date, stepping: activeHand.rule, by: amount, interval: model.minuteInterval,
            calendar: model.calendar)
        if let moved { commit(moved) }
    }

    /// Moves the time by seconds, which carry into the minute as minutes carry into the hour. The
    /// clock has no hand the keys move for the seconds, so only assistive technology steps them.
    func stepSeconds(by amount: Int) {
        guard isEnabled else { return }
        if let moved = ClockFace.date(model.date, steppingSecondsBy: amount, calendar: model.calendar) { commit(moved) }
    }

    /// The first letter of the AM or PM symbol sets that half of the day, as in the field and in
    /// the iOS time control (#92). Any other text stays the next responder's.
    override func insertText(_ insertString: Any) {
        guard let text = insertString as? String, text.count == 1, let letter = text.first, typeDayPeriod(letter) else {
            return super.insertText(insertString)
        }
    }

    /// `false` for a letter of no half of the day. The half already set changes nothing.
    func typeDayPeriod(_ letter: Character) -> Bool {
        guard isEnabled else { return false }
        var calendar = model.calendar
        calendar.locale = model.locale
        guard let moved = ClockFace.date(model.date, typingDayPeriod: letter, calendar: calendar) else { return false }
        commit(moved)
        return true
    }

    func toggleDayPeriod() {
        guard isEnabled else { return }
        if let moved = ClockFace.dateTogglingDayPeriod(model.date, calendar: model.calendar) { commit(moved) }
    }

    // MARK: Changes

    /// Takes a new time when it is allowed and tells the owner of the view.
    private func commit(_ date: Date) {
        guard model.allowed?.contains(date) ?? true, date != model.date else { return }
        model.date = date
        onChange?(date)
        post(.valueChanged)
    }
}

extension ClockView.Hand {
    /// The same hand in the rules target, which builds every date of the clock.
    fileprivate var rule: ClockFace.Hand {
        switch self {
        case .hour: .hour
        case .minute: .minute
        }
    }
}
