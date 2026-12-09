import AppKit
import MacDatePickerKit

/// One month of days with its title and navigation: the calendar half of the graphical style.
final class MonthView: PickerPartView {
    /// What the view shows. Setting it redraws the month.
    struct Model: Equatable {
        var displayedMonth: Date
        var selection: ClosedRange<Date>?
        var today: Date
        var allowed: ClosedRange<Date>?
        var calendar: Calendar
        var locale: Locale
        var selectsRange = false
        /// The selection kinds of the iOS calendar. With several days or a week, `selection` is
        /// the day the keys move from, and the days drawn as selected come from here.
        var extras = SelectionExtension()
        /// Whether a press on the title opens the menu of months and years: an extension.
        var jumps = false
        /// Whether a press on the selected day of an optional date clears it: an extension.
        var deselects = false
    }

    var model: Model {
        didSet {
            guard model != oldValue else { return }
            reload(previous: oldValue)
            if model.displayedMonth != oldValue.displayedMonth, Self.month(of: model) != Self.month(of: oldValue) {
                onDisplayedMonthChange?()
            }
        }
    }

    /// Called after the view shows another month, whoever changed it.
    var onDisplayedMonthChange: (() -> Void)?

    private static func month(of model: Model) -> Date {
        MonthNavigation(displaying: model.displayedMonth, calendar: model.calendar).displayed
    }

    /// Whether the first click in a window that is not the key window already picks a day. The
    /// overlay's month takes it, so one click on a day picks it (#51); the graphical style keeps
    /// AppKit's default.
    var picksOnFirstClick = false

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { picksOnFirstClick }

    /// What the app says about single days: extensions from `UICalendarView`, all `nil` by default.
    struct DayRules {
        /// Called with the first instant of a day; `false` makes the day unavailable.
        var canSelect: (@MainActor (Date) -> Bool)?
        /// Called with the first instant of a day; the mark drawn under its number, or `nil`.
        var mark: (@MainActor (Date) -> MacDatePickerMark?)?

        var isEmpty: Bool { canSelect == nil && mark == nil }
    }

    var dayRules = DayRules() {
        didSet { reloadDayRules() }
    }

    /// The answers of `dayRules.canSelect` by day, asked once and kept until the month or the
    /// rules change.
    var availableDays: [Date: Bool] = [:]
    /// The answers of `dayRules.mark` by day, kept the same way; a day without a mark is kept too.
    var marks: [Date: MacDatePickerMark?] = [:]

    /// Called when the person picks a day or a range of days.
    var onSelect: ((ClosedRange<Date>) -> Void)?
    /// Called when the person clears the optional date.
    var onClear: (() -> Void)?
    /// Called when Tab or Shift-Tab leaves the view, in place of the window's key view loop. The
    /// calendar overlay sets it, to close and give the focus back to its field's window.
    var onLeave: ((_ forward: Bool) -> Void)?

    /// Called for Escape, in place of the next responder. The calendar overlay sets it, to close.
    var onCancel: (() -> Void)?

    let gridCache = MonthGridCache()
    private(set) var grid: MonthGrid
    /// Whether the accessibility children no longer match the grid. They are built when asked for,
    /// never on a change, so a drag pays nothing for them.
    var accessibilityIsStale = true
    /// The first day of a range while the pointer drags.
    var dragAnchor: Date?
    /// Shows a menu at a point of the view, with an item at that point, or the menu's top left
    /// with none, as `NSMenu.popUp(positioning:at:in:)`. A test records the menu instead, since a
    /// shown menu waits for the person.
    var popUpMenu: (_ menu: NSMenu, _ item: NSMenuItem?, _ point: CGPoint, _ view: NSView) -> Void = {
        menu, item, point, view in
        _ = menu.popUp(positioning: item, at: point, in: view)
    }
    /// The presses on a day so far, so that the changes of one drag are told apart from the next.
    var pressCount = 0

    init(model: Model) {
        self.model = model
        isRightToLeft = Self.isRightToLeft(model.locale)
        grid = Self.grid(for: model, from: gridCache)
        super.init(frame: CGRect(origin: .zero, size: MonthMetrics.size))
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
    }

    override var intrinsicContentSize: NSSize { MonthMetrics.size }
    override var acceptsFirstResponder: Bool { isEnabled }

    /// The title as it was last fitted into its row, for the full title and the room it names.
    var fittedTitle: (full: String, room: CGFloat, shown: ShownTitle)?

    /// Whether the days run from the right, the title is at the right and the arrows at the left.
    /// It follows the locale alone, as the native month: a layout direction set on the control or
    /// by SwiftUI moves nothing (https://github.com/martonpaulo/MacDatePicker/issues/22).
    private(set) var isRightToLeft: Bool

    private static func isRightToLeft(_ locale: Locale) -> Bool {
        locale.language.characterDirection == .rightToLeft
    }

    private static func grid(for model: Model, from cache: MonthGridCache) -> MonthGrid {
        var selection = model.selection
        switch model.extras.kind {
        case .native, .duration: break
        // The date that was cleared stays in the model, so the next one takes its time of day.
        case .optionalDate: if model.extras.isEmpty { selection = nil }
        case .multipleDates: selection = nil
        case .weekOfYear:
            selection = selection.flatMap {
                DaySelection.Week(containing: $0.lowerBound, calendar: model.calendar).range(calendar: model.calendar)
            }
        }
        let grid = cache.grid(
            displaying: model.displayedMonth,
            selection: selection,
            today: model.today,
            allowed: model.allowed,
            calendar: model.calendar,
            locale: model.locale
        )
        guard model.extras.kind == .multipleDates else { return grid }
        return grid.selecting(model.extras.days, calendar: model.calendar)
    }

    private func reload(previous: Model) {
        if model.locale != previous.locale { isRightToLeft = Self.isRightToLeft(model.locale) }
        let wordsChanged = model.calendar != previous.calendar || model.locale != previous.locale
        if wordsChanged {
            forgetDrawnText()
            fittedTitle = nil
        }
        // A model that gives the same days and the same title, such as another time of the same
        // day, draws nothing again (#61).
        let sameLook = !wordsChanged && model.jumps == previous.jumps && model.allowed == previous.allowed
        reloadGrid(onlyWhenChanged: sameLook)
        // Another month is another set of days for assistive technology (#59).
        if !model.calendar.isDate(model.displayedMonth, equalTo: previous.displayedMonth, toGranularity: .month) {
            post(.layoutChanged)
        }
    }

    /// Brings the grid up to date with the model and the day rules.
    /// - Parameter days: The only days to draw again, or `nil` for the whole month.
    /// - Parameter onlyWhenChanged: Whether a grid equal to the one drawn draws nothing again.
    func reloadGrid(redrawing days: [CGRect]? = nil, onlyWhenChanged: Bool = false) {
        // The cache formats a month once, so a new selection or a month seen before costs no words.
        let fresh = Self.grid(for: model, from: gridCache)
        let reloaded = dayRules.isEmpty ? fresh : applyingDayRules(to: fresh)
        if onlyWhenChanged, reloaded == grid { return }
        grid = reloaded
        if let days { days.forEach(setNeedsDisplay) } else { needsDisplay = true }
        noteFocusRingMaskChanged()
        accessibilityIsStale = true
    }

    // MARK: Geometry

    func dayRect(at index: Int) -> CGRect {
        let column = index % MonthGrid.daysPerWeek
        let row = index / MonthGrid.daysPerWeek
        return CGRect(
            x: columnX(column),
            y: MonthMetrics.daysTop + CGFloat(row) * MonthMetrics.cell,
            width: MonthMetrics.cell,
            height: MonthMetrics.cell
        )
    }

    func columnX(_ column: Int) -> CGFloat {
        let visual = isRightToLeft ? MonthGrid.daysPerWeek - 1 - column : column
        return MonthMetrics.padding + CGFloat(visual) * MonthMetrics.cell
    }

    func dayIndex(at point: CGPoint) -> Int? {
        (0..<MonthGrid.dayCount).first { dayRect(at: $0).contains(point) }
    }

    func navigationRect(_ control: MonthNavigationControl) -> CGRect {
        let side = MonthMetrics.navigationButton
        let count = CGFloat(MonthNavigationControl.allCases.count)
        let position = CGFloat(control.rawValue)
        let x =
            isRightToLeft
            ? MonthMetrics.padding + (count - 1 - position) * side
            : bounds.maxX - MonthMetrics.padding - (count - position) * side
        return CGRect(x: x, y: MonthMetrics.padding + (MonthMetrics.headerHeight - side) / 2, width: side, height: side)
    }

    func navigationControl(at point: CGPoint) -> MonthNavigationControl? {
        MonthNavigationControl.allCases.first { navigationRect($0).contains(point) }
    }

    /// The circle a selected day is drawn in.
    func markRect(at index: Int) -> CGRect {
        let inset = (MonthMetrics.cell - MonthMetrics.mark) / 2
        return dayRect(at: index).insetBy(dx: inset, dy: inset)
    }

    /// The day that keyboard focus sits on: the start of the selection.
    var focusedIndex: Int? {
        guard model.extras.kind == .multipleDates || model.extras.kind == .weekOfYear else {
            return grid.days.firstIndex { $0.rangePosition == .single || $0.rangePosition == .start }
        }
        // The selected days are not where the keys are: the focus is the model's own day.
        guard let focus = model.selection?.lowerBound else { return nil }
        let day = model.calendar.startOfDay(for: focus)
        return grid.days.firstIndex { $0.date == day }
    }

    // MARK: Focus ring

    /// The day the focus ring is drawn on: the focused day, or, when the shown month holds no
    /// selected day or the optional date is empty, today when the month shows it and else the
    /// month's first day, so the month always shows that it has the focus (#59).
    var focusRingIndex: Int? {
        focusedIndex
            ?? grid.days.firstIndex { $0.isToday && $0.isInDisplayedMonth }
            ?? grid.days.firstIndex(where: \.isInDisplayedMonth)
    }

    override func drawFocusRingMask() {
        guard let index = focusRingIndex else { return }
        NSBezierPath(ovalIn: markRect(at: index)).fill()
    }

    override var focusRingMaskBounds: NSRect {
        focusRingIndex.map(markRect(at:)) ?? .zero
    }
}
