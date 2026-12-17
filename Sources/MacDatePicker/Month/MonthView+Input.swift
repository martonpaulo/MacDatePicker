import AppKit
import MacDatePickerKit

extension MonthView {
    // MARK: Pointer

    override func mouseDown(with event: NSEvent) {
        guard isEnabled else { return }
        window?.makeFirstResponder(self)
        let point = convert(event.locationInWindow, from: nil)
        if model.jumps, jumpRect.contains(point) {
            openJumpMenu(jumpPart(at: point))
        } else if let control = navigationControl(at: point) {
            navigate(control)
        } else if let index = dayIndex(at: point) {
            let flags = event.modifierFlags
            press(dayAt: index, flags.contains(.command) ? .toggle : flags.contains(.shift) ? .extend : .only)
        }
    }

    /// A press on a day. A day of the month before or after only shows that month, and Shift in
    /// range mode keeps the start of the range: both as the native control does. Among several
    /// days the press picks as in a Mac list: alone, with Command or with Shift.
    func press(dayAt index: Int, _ pick: DaySelection.Days.Pick = .only) {
        let day = grid.days[index]
        guard day.isSelectable else { return }
        guard day.isInDisplayedMonth else {
            model.displayedMonth = day.date
            return
        }
        switch model.extras.kind {
        case .native, .duration: break
        case .multipleDates: return select(day.date...day.date, picking: pick)
        // A press inside the selected week changes nothing, as on iOS. A press on the selected
        // date clears it when the app allows it, as `UICalendarView` with a delegate that lets
        // `nil` be selected (#93); otherwise it changes nothing.
        case .weekOfYear: if day.rangePosition != nil { return }
        case .optionalDate:
            guard day.rangePosition == nil else {
                if model.deselects { _ = clearOptionalDate() }
                return
            }
        }
        if pick == .extend, model.selectsRange, let selected = model.selection?.lowerBound {
            let start = model.calendar.startOfDay(for: selected)
            select(min(start, day.date)...max(start, day.date), follow: false)
            return
        }
        dragAnchor = model.selectsRange ? day.date : nil
        pressCount += 1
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

    /// Whether a press in range mode is held, so that its drag changes the range again.
    var isDraggingRange: Bool { dragAnchor != nil }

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

    /// Return and Space add or remove the focused day of several days. In the other kinds Space
    /// opens the month and year menu while the jump is allowed, as Space opens a focused pop-up
    /// button (#91); otherwise the keys stay the next responder's.
    override func insertNewline(_ sender: Any?) {
        if !toggleFocusedDay() { super.insertNewline(sender) }
    }

    override func insertText(_ insertString: Any) {
        guard insertString as? String == " ", toggleFocusedDay() || openJumpMenuWithKey() else {
            return super.insertText(insertString)
        }
    }

    /// Space opens the month and year menu. `false` when the jump is off or the month disabled.
    private func openJumpMenuWithKey() -> Bool {
        guard isEnabled, model.jumps else { return false }
        openJumpMenu()
        return true
    }

    func toggleFocusedDay() -> Bool {
        guard isEnabled, model.extras.kind == .multipleDates else { return false }
        if let index = focusedIndex ?? grid.days.firstIndex(where: \.isToday) { press(dayAt: index, .toggle) }
        return true
    }

    /// Delete and forward Delete clear the optional date, as they clear a Mac field. In the other
    /// kinds they stay the next responder's.
    override func deleteBackward(_ sender: Any?) {
        if !clearOptionalDate() { super.deleteBackward(sender) }
    }

    override func deleteForward(_ sender: Any?) {
        if !clearOptionalDate() { super.deleteForward(sender) }
    }

    /// Leaves the optional date with no date. `false` when there is nothing to clear.
    func clearOptionalDate() -> Bool {
        guard isEnabled, model.extras.kind == .optionalDate, !model.extras.isEmpty else { return false }
        model.extras.isEmpty = true
        onClear?()
        post(.valueChanged)
        return true
    }

    override func insertTab(_ sender: Any?) { leave(forward: true) }
    override func insertBacktab(_ sender: Any?) { leave(forward: false) }

    override func cancelOperation(_ sender: Any?) {
        if let onCancel { onCancel() } else { super.cancelOperation(sender) }
    }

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
        guard isEnabled else { return }
        let extended = SelectionRules.extending(current, byDays: days, allowed: model.allowed, calendar: model.calendar)
        guard let extended else { return }
        select(extended, follow: false, keepsTimeOfDay: false)
    }

    /// An arrow key. With unavailable days it goes to the nearest day that can be selected.
    func moveSelection(_ move: DayAvailability.Move) {
        guard isEnabled else { return }
        let from = model.selection?.lowerBound ?? model.today
        guard let target = availability.moving(from, move, calendar: model.calendar) else { return }
        select(target...target, keepsTimeOfDay: false)
    }

    // MARK: Changes

    /// The date whose month the dot between the arrows shows: the selected date, or today while
    /// none is selected.
    var homeDate: Date { model.selection?.lowerBound ?? model.today }

    /// The arrows stop at the first and the last month that hold an allowed date.
    func navigate(_ control: MonthNavigationControl) {
        let navigation = MonthNavigation(
            displaying: model.displayedMonth, allowed: model.allowed, calendar: model.calendar)
        switch control {
        case .previous: model.displayedMonth = navigation.previous ?? model.displayedMonth
        case .next: model.displayedMonth = navigation.next ?? model.displayedMonth
        case .today: model.displayedMonth = homeDate
        }
    }

    /// Selects days, given at the start of each day, keeping the time of day the selection had, as
    /// the native control does.
    /// - Parameters:
    ///   - follow: Whether the displayed month moves to the selection's first day.
    ///   - picking: How the day joins or leaves the several selected days, or `nil` to keep them.
    func select(
        _ days: ClosedRange<Date>, follow: Bool = true, keepsTimeOfDay: Bool = true,
        picking: DaySelection.Days.Pick? = nil
    ) {
        var selection = days
        if keepsTimeOfDay, let current = model.selection?.lowerBound {
            selection = SelectionRules.days(days, atTimeOf: current, calendar: model.calendar)
        }
        // One assignment, so the view reloads once.
        var changed = model
        changed.selection = selection
        changed.extras.isEmpty = false
        if let picking {
            let rule = availability
            changed.extras.days.pick(
                days.lowerBound, picking, from: model.selection?.lowerBound, calendar: model.calendar
            ) { rule.isSelectable($0, calendar: model.calendar) }
        }
        if follow { changed.displayedMonth = selection.lowerBound }
        let isNew = changed != model
        model = changed
        onSelect?(selection)
        // Assistive technology hears the new day, and reads it in the selected children (#59).
        guard isNew else { return }
        post(.valueChanged)
        post(.selectedChildrenChanged)
    }
}
