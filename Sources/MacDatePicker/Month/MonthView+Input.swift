import AppKit
import MacDatePickerKit

extension MonthView {
    // MARK: Pointer

    override func mouseDown(with event: NSEvent) {
        guard isEnabled else { return }
        window?.makeFirstResponder(self)
        let point = convert(event.locationInWindow, from: nil)
        if let control = navigationControl(at: point) {
            navigate(control)
        } else if let index = dayIndex(at: point), grid.days[index].isSelectable {
            let date = grid.days[index].date
            dragAnchor = model.selectsRange ? date : nil
            select(date...date)
        }
    }

    override func mouseDragged(with event: NSEvent) {
        guard isEnabled, let anchor = dragAnchor else { return }
        let point = convert(event.locationInWindow, from: nil)
        guard let index = dayIndex(at: point), grid.days[index].isSelectable else { return }
        let date = grid.days[index].date
        select(min(anchor, date)...max(anchor, date), follow: false)
    }

    override func mouseUp(with event: NSEvent) {
        dragAnchor = nil
    }

    // MARK: Keyboard

    override func keyDown(with event: NSEvent) {
        interpretKeyEvents([event])
    }

    override func moveLeft(_ sender: Any?) { moveSelection(byDays: isRightToLeft ? 1 : -1) }
    override func moveRight(_ sender: Any?) { moveSelection(byDays: isRightToLeft ? -1 : 1) }
    override func moveUp(_ sender: Any?) { moveSelection(byDays: -MonthGrid.daysPerWeek) }
    override func moveDown(_ sender: Any?) { moveSelection(byDays: MonthGrid.daysPerWeek) }

    override func moveLeftAndModifySelection(_ sender: Any?) { extendSelection(byDays: isRightToLeft ? 1 : -1) }
    override func moveRightAndModifySelection(_ sender: Any?) { extendSelection(byDays: isRightToLeft ? -1 : 1) }
    override func moveUpAndModifySelection(_ sender: Any?) { extendSelection(byDays: -MonthGrid.daysPerWeek) }
    override func moveDownAndModifySelection(_ sender: Any?) { extendSelection(byDays: MonthGrid.daysPerWeek) }

    /// Shift with an arrow: in range mode the start stays and the end moves, as the native control;
    /// in single mode it is the arrow alone.
    func extendSelection(byDays days: Int) {
        guard model.selectsRange, let current = model.selection else { return moveSelection(byDays: days) }
        guard isEnabled, let end = model.calendar.date(byAdding: .day, value: days, to: current.upperBound) else {
            return
        }
        guard model.allowed?.contains(end) ?? true, end >= current.lowerBound else { return }
        select(current.lowerBound...end, follow: false, keepsTimeOfDay: false)
    }

    func moveSelection(byDays days: Int) {
        guard isEnabled else { return }
        let from = model.selection?.lowerBound ?? model.today
        guard let target = model.calendar.date(byAdding: .day, value: days, to: from) else { return }
        guard model.allowed?.contains(target) ?? true else { return }
        select(target...target, keepsTimeOfDay: false)
    }

    // MARK: Changes

    func navigate(_ control: MonthNavigationControl) {
        switch control {
        case .previous: shiftDisplayedMonth(by: -1)
        case .next: shiftDisplayedMonth(by: 1)
        case .today: model.displayedMonth = model.selection?.lowerBound ?? model.today
        }
    }

    private func shiftDisplayedMonth(by months: Int) {
        guard let month = model.calendar.date(byAdding: .month, value: months, to: model.displayedMonth) else { return }
        model.displayedMonth = month
    }

    /// Selects days, keeping the time of day the selection had, as the native control does.
    /// - Parameter follow: Whether the displayed month moves to the selection's first day.
    func select(_ days: ClosedRange<Date>, follow: Bool = true, keepsTimeOfDay: Bool = true) {
        var selection = days
        if keepsTimeOfDay, let current = model.selection?.lowerBound {
            let time = model.calendar.dateComponents([.hour, .minute, .second, .nanosecond], from: current)
            let lower = model.calendar.date(byAdding: time, to: days.lowerBound) ?? days.lowerBound
            selection = lower...max(lower, days.upperBound)
        }
        model.selection = selection
        if follow { model.displayedMonth = selection.lowerBound }
        onSelect?(selection)
    }
}
