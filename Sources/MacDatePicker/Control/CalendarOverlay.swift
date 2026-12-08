import AppKit
import MacDatePickerKit

/// The calendar a text style shows under its field when `presentsCalendarOverlay` is on: the
/// month view in a native popover. The field stays visible and keeps the keyboard.
final class CalendarOverlay {
    /// The month shown, from the first time the overlay is wanted until it closes.
    private(set) var monthView: MonthView?
    private var popover: NSPopover?

    /// The app's rules about single days, for the month shown now and the next one.
    var dayRules = MonthView.DayRules() {
        didSet { monthView?.dayRules = dayRules }
    }

    /// The app's tint for the selection, for the month shown now and the next one.
    var tint: NSColor? {
        didSet { monthView?.tint = tint }
    }

    /// Called with the day the person picks, at the time of day the date had.
    var onSelect: ((Date) -> Void)?
    /// Called when Tab or Shift-Tab leaves the month: the overlay has closed, and the focus moves
    /// on in the field's window.
    var onLeave: ((_ forward: Bool) -> Void)?

    /// Shows the month of a date under a view, or brings the month already shown up to date. A
    /// view whose window is not on screen gets the month and no popover.
    func present(date: Date, allowed: ClosedRange<Date>?, calendar: Calendar, locale: Locale, under anchor: NSView) {
        let month = monthView ?? makeMonthView(date: date, calendar: calendar, locale: locale)
        var model = month.model
        if model.selection?.lowerBound != date { model.displayedMonth = date }
        model.selection = date...date
        model.allowed = allowed
        model.calendar = calendar
        model.locale = locale
        month.model = model
        guard anchor.window?.isVisible == true, popover?.isShown != true else { return }
        let popover = self.popover ?? makePopover(holding: month)
        popover.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .maxY)
    }

    func close() {
        popover?.close()
        popover = nil
        monthView = nil
    }

    private func makeMonthView(date: Date, calendar: Calendar, locale: Locale) -> MonthView {
        let month = MonthView(
            model: MonthView.Model(
                displayedMonth: date, selection: date...date, today: .now, allowed: nil, calendar: calendar,
                locale: locale))
        // The popover is the surface.
        month.isBezeled = false
        month.dayRules = dayRules
        month.tint = tint
        month.onSelect = { [weak self] days in self?.onSelect?(days.lowerBound) }
        month.onLeave = { [weak self] forward in
            self?.close()
            self?.onLeave?(forward)
        }
        monthView = month
        return month
    }

    private func makePopover(holding month: MonthView) -> NSPopover {
        let controller = NSViewController()
        controller.view = month
        let popover = NSPopover()
        popover.contentViewController = controller
        popover.contentSize = month.intrinsicContentSize
        // The control closes it: when a time segment is selected or the focus leaves the field.
        popover.behavior = .applicationDefined
        self.popover = popover
        return popover
    }
}
