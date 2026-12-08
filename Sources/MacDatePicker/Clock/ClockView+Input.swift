import AppKit
import MacDatePickerKit

extension ClockView {
    private static let minutesPerHour = 60
    private static let hoursPerHalfDay = ClockFace.hourCount

    // MARK: Pointer

    override func mouseDown(with event: NSEvent) {
        guard isEnabled else { return }
        window?.makeFirstResponder(self)
        let point = convert(event.locationInWindow, from: nil)
        if face.dayPeriodSymbol != nil, dayPeriodRect.contains(point) {
            toggleDayPeriod()
            return
        }
        activeHand = hand(at: point)
        moveActiveHand(to: point)
    }

    override func mouseDragged(with event: NSEvent) {
        guard isEnabled else { return }
        moveActiveHand(to: convert(event.locationInWindow, from: nil))
    }

    /// The hand a press takes: the hour hand near the centre, the minute hand near the rim.
    func hand(at point: CGPoint) -> Hand {
        hypot(point.x - center.x, point.y - center.y) <= ClockMetrics.hourHandReach ? .hour : .minute
    }

    /// Turns the active hand to point at a place on the face. The other parts of the time stay.
    func moveActiveHand(to point: CGPoint) {
        let turn = angle(of: point) / 360
        var time = model.calendar.dateComponents([.hour, .minute], from: model.date)
        switch activeHand {
        case .minute:
            time.minute = Int((turn * Double(Self.minutesPerHour)).rounded()) % Self.minutesPerHour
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

    /// Moves the time by one unit of the active hand. Minutes carry into the hour.
    func step(by amount: Int) {
        guard isEnabled else { return }
        let unit: Calendar.Component = activeHand == .hour ? .hour : .minute
        guard let moved = model.calendar.date(byAdding: unit, value: amount, to: model.date) else { return }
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
