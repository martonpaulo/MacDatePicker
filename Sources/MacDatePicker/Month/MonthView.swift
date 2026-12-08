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

    /// Whether the view draws its own surface and outline.
    var isBezeled = true {
        didSet { needsDisplay = true }
    }

    /// What the app says about single days: extensions from `UICalendarView`, all `nil` by default.
    struct DayRules {
        /// Called with the first instant of a day; `false` makes the day unavailable.
        var canSelect: (@MainActor (Date) -> Bool)?
    }

    var dayRules = DayRules() {
        didSet { reloadDayRules() }
    }

    /// The answers of `dayRules.canSelect` by day, asked once and kept until the month or the
    /// rules change.
    var availableDays: [Date: Bool] = [:]

    /// Called when the person picks a day or a range of days.
    var onSelect: ((ClosedRange<Date>) -> Void)?
    /// Called when Tab or Shift-Tab leaves the view, in place of the window's key view loop. The
    /// calendar overlay sets it, to close and give the focus back to its field's window.
    var onLeave: ((_ forward: Bool) -> Void)?

    private let gridCache = MonthGridCache()
    private(set) var grid: MonthGrid
    /// Whether the accessibility children no longer match the grid. They are built when asked for,
    /// never on a change, so a drag pays nothing for them.
    var accessibilityIsStale = true
    /// The first day of a range while the pointer drags.
    var dragAnchor: Date?

    init(model: Model) {
        self.model = model
        grid = Self.grid(for: model, from: gridCache)
        super.init(frame: CGRect(origin: .zero, size: MonthMetrics.size))
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
    }

    override var intrinsicContentSize: NSSize { MonthMetrics.size }
    override var acceptsFirstResponder: Bool { isEnabled }

    var isRightToLeft: Bool { userInterfaceLayoutDirection == .rightToLeft }

    private static func grid(for model: Model, from cache: MonthGridCache) -> MonthGrid {
        cache.grid(
            displaying: model.displayedMonth,
            selection: model.selection,
            today: model.today,
            allowed: model.allowed,
            calendar: model.calendar,
            locale: model.locale
        )
    }

    private func reload(previous: Model) {
        if model.calendar != previous.calendar || model.locale != previous.locale { forgetDrawnText() }
        reloadGrid()
    }

    /// Brings the grid up to date with the model and the day rules.
    func reloadGrid() {
        // The cache formats a month once, so a new selection or a month seen before costs no words.
        let fresh = Self.grid(for: model, from: gridCache)
        grid = dayRules.canSelect == nil ? fresh : applyingDayRules(to: fresh)
        needsDisplay = true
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
        grid.days.firstIndex { $0.rangePosition == .single || $0.rangePosition == .start }
    }

    // MARK: Focus ring

    override func drawFocusRingMask() {
        guard let index = focusedIndex else { return }
        NSBezierPath(ovalIn: markRect(at: index)).fill()
    }

    override var focusRingMaskBounds: NSRect {
        focusedIndex.map(markRect(at:)) ?? .zero
    }
}
