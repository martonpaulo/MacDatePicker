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

    /// Whether a click on the month title opens the menu of months and years, for the month shown
    /// now and the next one: the same calendar as the graphical style's, as the compact
    /// `UIDatePicker` opens the inline one.
    var jumps = false {
        didSet { monthView?.model.jumps = jumps }
    }

    /// Called with the day the person picks, at the time of day the date had.
    var onSelect: ((Date) -> Void)?
    /// Called when Tab or Shift-Tab leaves the month: the overlay has closed, and the focus moves
    /// on in the field's window.
    var onLeave: ((_ forward: Bool) -> Void)?
    /// Called for Escape in the month. The owner closes the overlay.
    var onCancel: (() -> Void)?

    /// The date a day picked for a field with no date takes its time of day from, or `nil` while
    /// the field holds a date.
    private var startOfEmptyField: Date?

    /// Shows the month of a date under a view, or brings the month already shown up to date. A
    /// view whose window is not on screen gets the month and no popover.
    /// - Parameters:
    ///   - date: The selected date, or the date a field with no date starts from.
    ///   - isEmpty: Whether the field holds no date: the month then marks no day.
    ///   - today: The day the month marks as today, from the control's one source of it.
    func present(
        date: Date, isEmpty: Bool, allowed: ClosedRange<Date>?, today: Date, calendar: Calendar, locale: Locale,
        under anchor: NSView
    ) {
        let selection = isEmpty ? nil : date...date
        startOfEmptyField = isEmpty ? date : nil
        let month =
            monthView
            ?? makeMonthView(date: date, selection: selection, today: today, calendar: calendar, locale: locale)
        var model = month.model
        // A field that stays empty keeps the month the person moved to.
        if model.selection != selection { model.displayedMonth = date }
        model.selection = selection
        model.allowed = allowed
        model.today = today
        model.calendar = calendar
        model.locale = locale
        model.jumps = jumps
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

    private func makeMonthView(
        date: Date, selection: ClosedRange<Date>?, today: Date, calendar: Calendar, locale: Locale
    ) -> MonthView {
        let month = MonthView(
            model: MonthView.Model(
                displayedMonth: date, selection: selection, today: today, allowed: nil, calendar: calendar,
                locale: locale))
        // The popover is the surface.
        month.isBezeled = false
        month.picksOnFirstClick = true
        month.dayRules = dayRules
        month.tint = tint
        month.onSelect = { [weak self, unowned month] days in
            self?.picked(days.lowerBound, calendar: month.model.calendar)
        }
        month.onCancel = { [weak self] in self?.onCancel?() }
        month.onLeave = { [weak self] forward in
            self?.close()
            self?.onLeave?(forward)
        }
        monthView = month
        return month
    }

    /// A day picked in the month. The month keeps the time of day of its selection; without one,
    /// the day takes the time of the date the empty field starts from.
    private func picked(_ day: Date, calendar: Calendar) {
        guard let start = startOfEmptyField else {
            onSelect?(day)
            return
        }
        onSelect?(SelectionRules.date(on: day, atTimeOf: start, calendar: calendar))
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
