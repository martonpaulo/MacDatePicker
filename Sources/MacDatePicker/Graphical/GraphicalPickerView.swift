import AppKit
import MacDatePickerKit

/// The graphical style: the month, the clock, or both on one surface with a hairline between them.
final class GraphicalPickerView: PickerPartView {
    /// What the view shows. Setting it updates the month and the clock.
    struct Model: Equatable {
        /// The selected instant, or the start of the selected range.
        var date: Date
        /// The seconds from `date` to the end of the range. Zero for a single date.
        var timeInterval: TimeInterval = 0
        var showsDate = true
        var showsTime = false
        var showsSeconds = false
        var selectsRange = false
        var allowed: ClosedRange<Date>?
        var today: Date
        var calendar: Calendar
        var locale: Locale
        /// The minutes the clock's minute hand stops at: an extension, every minute by default.
        var minuteInterval = MinuteInterval.standard
        /// The selection kinds of the iOS calendar, for the month.
        var extras = SelectionExtension()
    }

    enum Metrics {
        /// The space on each side of the clock when it shares the surface with the month.
        static let clockMargin = PickerStyle.Spacing.partMargin
        /// The space above and below the hairline.
        static let dividerInset = PickerStyle.Spacing.dividerInset
        static let dividerWidth = PickerStyle.Stroke.outline
    }

    var model: Model {
        didSet { if model != oldValue { apply(previous: oldValue) } }
    }

    var isEnabled = true {
        didSet {
            monthView.isEnabled = isEnabled
            clockView.isEnabled = isEnabled
            dim(!isEnabled)
        }
    }

    /// Whether the control draws its surface and outline.
    var isBezeled = true {
        didSet { updateBezels() }
    }

    /// Called when the person changes the date, the time or the range.
    var onChange: ((_ date: Date, _ timeInterval: TimeInterval) -> Void)?

    let monthView: MonthView
    let clockView: ClockView

    init(model: Model) {
        self.model = model
        monthView = MonthView(
            model: MonthView.Model(
                displayedMonth: model.date,
                selection: Self.selection(of: model),
                today: model.today,
                allowed: model.allowed,
                calendar: model.calendar,
                locale: model.locale,
                selectsRange: model.selectsRange
            ))
        clockView = ClockView(model: Self.clockModel(of: model))
        super.init(frame: .zero)
        monthView.dimsWhenDisabled = false
        clockView.dimsWhenDisabled = false
        monthView.onSelect = { [weak self] days in
            self?.commit(date: days.lowerBound, timeInterval: days.upperBound.timeIntervalSince(days.lowerBound))
        }
        monthView.onClear = { [weak self] in
            guard let self else { return }
            commit(date: self.model.date, timeInterval: self.model.timeInterval)
        }
        clockView.onChange = { [weak self] date in
            guard let self else { return }
            commit(date: date, timeInterval: self.model.timeInterval)
        }
        addSubview(monthView)
        addSubview(clockView)
        updateParts()
        setFrameSize(intrinsicContentSize)
    }

    private var showsBoth: Bool { model.showsDate && model.showsTime }

    override var intrinsicContentSize: NSSize {
        if showsBoth {
            let clock = ClockMetrics.diameter + Metrics.clockMargin * 2
            return CGSize(
                width: MonthMetrics.size.width + Metrics.dividerWidth + clock, height: MonthMetrics.size.height)
        }
        return model.showsTime ? ClockMetrics.size : MonthMetrics.size
    }

    private static func clockModel(of model: Model) -> ClockView.Model {
        ClockView.Model(
            date: model.date, showsSeconds: model.showsSeconds, allowed: model.allowed,
            calendar: model.calendar, locale: model.locale, minuteInterval: model.minuteInterval)
    }

    private static func selection(of model: Model) -> ClosedRange<Date> {
        model.date...model.date.addingTimeInterval(max(0, model.timeInterval))
    }

    // MARK: Model to parts

    private func apply(previous: Model) {
        var month = monthView.model
        month.selection = Self.selection(of: model)
        month.extras = model.extras
        month.today = model.today
        month.allowed = model.allowed
        month.calendar = model.calendar
        month.locale = model.locale
        month.selectsRange = model.selectsRange
        // A date set from outside shows its month, as the native control does.
        if model.date != previous.date, model.date != monthView.model.selection?.lowerBound {
            month.displayedMonth = model.date
        }
        // New limits that leave the month shown outside show the nearest allowed month, as
        // `UICalendarView` does when its available range changes.
        if model.allowed != previous.allowed {
            month.displayedMonth = MonthNavigation.month(
                showing: month.displayedMonth, allowed: model.allowed, calendar: model.calendar)
        }
        monthView.model = month
        clockView.model = Self.clockModel(of: model)
        if model.showsDate != previous.showsDate || model.showsTime != previous.showsTime { updateParts() }
    }

    private func updateParts() {
        monthView.isHidden = !model.showsDate
        clockView.isHidden = !model.showsTime
        updateBezels()
        invalidateIntrinsicContentSize()
        needsLayout = true
    }

    private func updateBezels() {
        // On the shared surface this view draws the one outline.
        monthView.isBezeled = isBezeled && !showsBoth
        clockView.isBezeled = isBezeled && !showsBoth
        needsDisplay = true
    }

    private func commit(date: Date, timeInterval: TimeInterval) {
        // One assignment, so the parts update once.
        var changed = model
        changed.date = date
        changed.timeInterval = timeInterval
        // The month has already toggled a day or cleared the date.
        changed.extras = monthView.model.extras
        model = changed
        onChange?(date, timeInterval)
    }

    // MARK: Layout and drawing

    /// The hairline between the month and the clock. The month is at the left in every locale and
    /// layout direction, as in the native control.
    var dividerRect: CGRect {
        CGRect(
            x: MonthMetrics.size.width, y: Metrics.dividerInset, width: Metrics.dividerWidth,
            height: bounds.height - Metrics.dividerInset * 2)
    }

    override func layout() {
        super.layout()
        guard showsBoth else {
            monthView.frame = CGRect(origin: .zero, size: MonthMetrics.size)
            clockView.frame = CGRect(origin: .zero, size: ClockMetrics.size)
            return
        }
        let clockArea = ClockMetrics.diameter + Metrics.clockMargin * 2
        let clockAreaX = MonthMetrics.size.width + Metrics.dividerWidth
        monthView.frame = CGRect(origin: .zero, size: MonthMetrics.size)
        clockView.frame = CGRect(
            x: clockAreaX + (clockArea - ClockMetrics.diameter) / 2,
            y: (bounds.height - ClockMetrics.diameter) / 2,
            width: ClockMetrics.diameter,
            height: ClockMetrics.diameter
        )
    }

    override func draw(_ dirtyRect: NSRect) {
        guard showsBoth else { return }
        if isBezeled {
            let path = NSBezierPath(
                roundedRect: outlineRect, xRadius: MonthMetrics.cornerRadius,
                yRadius: MonthMetrics.cornerRadius)
            path.drawAsSurface()
        }
        PickerStyle.Color.outline.setFill()
        dividerRect.fill()
    }
}
