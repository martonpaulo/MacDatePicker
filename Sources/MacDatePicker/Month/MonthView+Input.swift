import AppKit
import MacDatePickerKit

extension MonthView {
    // MARK: Pointer

    override func mouseDown(with event: NSEvent) {
        guard isEnabled else { return }
        window?.makeFirstResponder(self)
        let point = convert(event.locationInWindow, from: nil)
        if model.jumps, jumpRect.contains(point) {
            openJumpMenu()
        } else if let control = navigationControl(at: point) {
            navigate(control)
        } else if let index = dayIndex(at: point) {
            press(dayAt: index, extending: event.modifierFlags.contains(.shift))
        }
    }

    /// A press on a day. A day of the month before or after only shows that month, and Shift in
    /// range mode keeps the start of the range: both as the native control does.
    func press(dayAt index: Int, extending: Bool = false) {
        let day = grid.days[index]
        guard day.isSelectable else { return }
        guard day.isInDisplayedMonth else {
            model.displayedMonth = day.date
            return
        }
        switch model.extras.kind {
        case .native, .countDownTimer: break
        case .multipleDates: return select(day.date...day.date, toggling: true)
        // A press inside the selected week changes nothing, as on iOS.
        case .weekOfYear: if day.rangePosition != nil { return }
        case .optionalDate: if day.rangePosition != nil { return clearIfAllowed() }
        }
        if extending, model.selectsRange, let selected = model.selection?.lowerBound {
            let start = model.calendar.startOfDay(for: selected)
            select(min(start, day.date)...max(start, day.date), follow: false)
            return
        }
        dragAnchor = model.selectsRange ? day.date : nil
        select(day.date...day.date)
    }

    override func mouseDragged(with event: NSEvent) {
        guard isEnabled else { return }
        if let index = dayIndex(at: convert(event.locationInWindow, from: nil)) { drag(toDayAt: index) }
    }

    /// Dragging in range mode. A day outside the displayed month keeps the range as it is.
    func drag(toDayAt index: Int) {
        let day = grid.days[index]
        guard let anchor = dragAnchor, day.isSelectable, day.isInDisplayedMonth else { return }
        select(min(anchor, day.date)...max(anchor, day.date), follow: false)
    }

    override func mouseUp(with event: NSEvent) {
        dragAnchor = nil
    }

    // MARK: Keyboard

    override func keyDown(with event: NSEvent) {
        interpretKeyEvents([event])
    }

    override func moveLeft(_ sender: Any?) { moveSelection(isRightToLeft ? .dayForward : .dayBackward) }
    override func moveRight(_ sender: Any?) { moveSelection(isRightToLeft ? .dayBackward : .dayForward) }
    override func moveUp(_ sender: Any?) { moveSelection(.weekBackward) }
    override func moveDown(_ sender: Any?) { moveSelection(.weekForward) }

    override func moveLeftAndModifySelection(_ sender: Any?) { extendSelection(byDays: isRightToLeft ? 1 : -1) }
    override func moveRightAndModifySelection(_ sender: Any?) { extendSelection(byDays: isRightToLeft ? -1 : 1) }
    override func moveUpAndModifySelection(_ sender: Any?) { extendSelection(byDays: -MonthGrid.daysPerWeek) }
    override func moveDownAndModifySelection(_ sender: Any?) { extendSelection(byDays: MonthGrid.daysPerWeek) }

    /// Return and Space add or remove the focused day of several days, and clear the optional date
    /// when a second press may. In the native kinds they stay the next responder's.
    override func insertNewline(_ sender: Any?) {
        if !toggleFocusedDay() { super.insertNewline(sender) }
    }

    override func insertText(_ insertString: Any) {
        if insertString as? String != " " || !toggleFocusedDay() { super.insertText(insertString) }
    }

    func toggleFocusedDay() -> Bool {
        guard isEnabled else { return false }
        switch model.extras.kind {
        case .native, .weekOfYear, .countDownTimer: return false
        case .optionalDate: clearIfAllowed()
        case .multipleDates:
            guard let index = focusedIndex ?? grid.days.firstIndex(where: \.isToday) else { return true }
            press(dayAt: index)
        }
        return true
    }

    private func clearIfAllowed() {
        guard model.extras.clearsOnSecondPress, !model.extras.isEmpty else { return }
        model.extras.isEmpty = true
        onClear?()
    }

    override func insertTab(_ sender: Any?) { leave(forward: true) }
    override func insertBacktab(_ sender: Any?) { leave(forward: false) }

    private func leave(forward: Bool) {
        if let onLeave { return onLeave(forward) }
        if forward { window?.selectNextKeyView(self) } else { window?.selectPreviousKeyView(self) }
    }

    /// Shift with an arrow: in range mode the start stays and the end moves, as the native control;
    /// in single mode it is the arrow alone.
    func extendSelection(byDays days: Int) {
        guard model.selectsRange, let current = model.selection else {
            let forward = days > 0
            if abs(days) == 1 { return moveSelection(forward ? .dayForward : .dayBackward) }
            return moveSelection(forward ? .weekForward : .weekBackward)
        }
        guard isEnabled, let end = model.calendar.date(byAdding: .day, value: days, to: current.upperBound) else {
            return
        }
        guard model.allowed?.contains(end) ?? true, end >= current.lowerBound else { return }
        select(current.lowerBound...end, follow: false, keepsTimeOfDay: false)
    }

    /// An arrow key. With unavailable days it goes to the nearest day that can be selected.
    func moveSelection(_ move: DayAvailability.Move) {
        guard isEnabled else { return }
        let from = model.selection?.lowerBound ?? model.today
        if dayRules.canSelect != nil {
            guard let target = availability.moving(from, move, calendar: model.calendar) else { return }
            return select(target...target, keepsTimeOfDay: false)
        }
        guard let target = model.calendar.date(byAdding: .day, value: move.days, to: from) else { return }
        guard model.allowed?.contains(target) ?? true else { return }
        select(target...target, keepsTimeOfDay: false)
    }

    // MARK: Changes

    /// The arrows stop at the first and the last month that hold an allowed date.
    func navigate(_ control: MonthNavigationControl) {
        let navigation = MonthNavigation(
            displaying: model.displayedMonth, allowed: model.allowed, calendar: model.calendar)
        switch control {
        case .previous: model.displayedMonth = navigation.previous ?? model.displayedMonth
        case .next: model.displayedMonth = navigation.next ?? model.displayedMonth
        case .today: model.displayedMonth = model.selection?.lowerBound ?? model.today
        }
    }

    /// Selects days, given at the start of each day, keeping the time of day the selection had, as
    /// the native control does.
    /// - Parameters:
    ///   - follow: Whether the displayed month moves to the selection's first day.
    ///   - toggling: Whether the day joins or leaves the several selected days.
    func select(
        _ days: ClosedRange<Date>, follow: Bool = true, keepsTimeOfDay: Bool = true, toggling: Bool = false
    ) {
        var selection = days
        if keepsTimeOfDay, let current = model.selection?.lowerBound {
            let time = model.calendar.dateComponents([.hour, .minute, .second, .nanosecond], from: current)
            let lower = model.calendar.date(byAdding: time, to: days.lowerBound) ?? days.lowerBound
            let upper = model.calendar.date(byAdding: time, to: days.upperBound) ?? days.upperBound
            selection = lower...max(lower, upper)
        }
        // One assignment, so the view reloads once.
        var changed = model
        changed.selection = selection
        changed.extras.isEmpty = false
        if toggling { changed.extras.days.toggle(days.lowerBound, calendar: model.calendar) }
        if follow { changed.displayedMonth = selection.lowerBound }
        model = changed
        onSelect?(selection)
    }
}
