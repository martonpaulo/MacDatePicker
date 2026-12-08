import AppKit
import MacDatePickerKit

/// A date and time picker with the parameters of `NSDatePicker`.
///
/// Replace `NSDatePicker` with this class and keep the same properties, target and action. The
/// style, mode and element types are AppKit's own, so existing values pass through unchanged.
public final class MacDatePickerControl: NSControl {
    // MARK: Appearance

    /// The style of the control. The default is the native default, a text field with a stepper.
    public var datePickerStyle: NSDatePicker.Style = .textFieldAndStepper {
        didSet { if datePickerStyle != oldValue { applyAppearance() } }
    }

    /// Whether the control draws its surface and outline.
    public var isBezeled = true {
        didSet { applyAppearance() }
    }

    /// Whether the text styles draw a plain border when they have no bezel.
    public var isBordered = false {
        didSet { needsDisplay = true }
    }

    /// Whether the text styles fill their background with `backgroundColor`. Off by default, as natively.
    public var drawsBackground = false {
        didSet { needsDisplay = true }
    }

    /// The background of the text styles.
    public var backgroundColor: NSColor = PickerStyle.Color.surface {
        didSet { needsDisplay = true }
    }

    /// The colour of the text of the text styles.
    public var textColor: NSColor = PickerStyle.Color.text {
        didSet { needsDisplay = true }
    }

    /// Whether a text style shows the graphical calendar in a pop-up. Off by default, as natively.
    public var presentsCalendarOverlay = false

    // MARK: Range of the selection

    /// Whether the control selects one date or a range of dates.
    public var datePickerMode: NSDatePicker.Mode = .single {
        didSet { if datePickerMode != oldValue { store(dateValue: dateValue, timeInterval: timeInterval) } }
    }

    /// The parts of a date the control shows and edits.
    public var datePickerElements: NSDatePicker.ElementFlags = [.yearMonthDay, .hourMinuteSecond] {
        didSet { if datePickerElements != oldValue { applyModel() } }
    }

    /// The calendar of the control. `nil` uses the person's current calendar.
    public var calendar: Calendar? {
        didSet { applyModel() }
    }

    /// The locale of the control. `nil` uses the person's current locale.
    public var locale: Locale? {
        didSet { applyModel() }
    }

    /// The time zone of the control. `nil` uses the calendar's time zone.
    public var timeZone: TimeZone? {
        didSet { applyModel() }
    }

    // MARK: Value

    /// The selected date, or the start of the selected range. A value outside `minDate` and
    /// `maxDate` moves to the nearest allowed date.
    public var dateValue: Date {
        get { selection.dateValue }
        set { store(dateValue: newValue, timeInterval: timeInterval) }
    }

    /// The seconds from `dateValue` to the end of the range. Zero unless the mode is a range.
    public var timeInterval: TimeInterval {
        get { selection.timeInterval }
        set { store(dateValue: dateValue, timeInterval: newValue) }
    }

    /// The earliest date the control allows. `nil` sets no limit.
    public var minDate: Date? {
        didSet { store(dateValue: dateValue, timeInterval: timeInterval) }
    }

    /// The latest date the control allows. `nil` sets no limit.
    public var maxDate: Date? {
        didSet { store(dateValue: dateValue, timeInterval: timeInterval) }
    }

    /// Checks each change, attempted by the person or set in code, as the native control's does.
    public weak var delegate: (any MacDatePickerDelegate)?

    // MARK: State

    private var selection: SelectionRules.RangeSelection
    private let graphical: GraphicalPickerView

    public override init(frame frameRect: NSRect) {
        let now = Date.now
        selection = SelectionRules.range(dateValue: now, timeInterval: 0)
        graphical = GraphicalPickerView(
            model: GraphicalPickerView.Model(date: now, today: now, calendar: .current, locale: .current))
        super.init(frame: frameRect)
        addSubview(graphical)
        graphical.onChange = { [weak self] date, timeInterval in
            self?.personChanged(date: date, timeInterval: timeInterval)
        }
        applyModel()
        applyAppearance()
    }

    @available(*, unavailable)
    public required init?(coder: NSCoder) {
        fatalError("MacDatePickerControl is created in code")
    }

    public override var isFlipped: Bool { true }

    public override var isEnabled: Bool {
        didSet { graphical.isEnabled = isEnabled }
    }

    public override var intrinsicContentSize: NSSize { graphical.intrinsicContentSize }

    public override var fittingSize: NSSize { intrinsicContentSize }

    public override func sizeToFit() {
        setFrameSize(intrinsicContentSize)
    }

    public override func layout() {
        super.layout()
        graphical.frame = CGRect(origin: .zero, size: graphical.intrinsicContentSize)
    }

    // MARK: Resolved settings

    private var allowed: ClosedRange<Date>? {
        SelectionRules.allowedDates(minDate: minDate, maxDate: maxDate)
    }

    private var resolvedCalendar: Calendar {
        var resolved = calendar ?? .current
        if let locale { resolved.locale = locale }
        if let timeZone { resolved.timeZone = timeZone }
        return resolved
    }

    // MARK: Changes

    /// Stores a value set in code: clamped, checked by the delegate as the native control does,
    /// with no interval outside range mode, and no action sent.
    private func store(dateValue: Date, timeInterval: TimeInterval) {
        let stored = validated(dateValue: dateValue, timeInterval: timeInterval)
        guard stored != selection else { return applyModel() }
        selection = stored
        applyModel()
    }

    /// A change the person made: clamp, ask the delegate, store, then send the action when the
    /// value really changed.
    private func personChanged(date: Date, timeInterval: TimeInterval) {
        let previous = selection
        selection = validated(dateValue: date, timeInterval: timeInterval)
        applyModel()
        if selection != previous { sendAction(action, to: target) }
    }

    private var isAskingDelegate = false

    /// The value inside the limits, then as the delegate changes it, then inside the limits again.
    /// A value the delegate sets on the control while it is asked is not checked a second time.
    private func validated(dateValue: Date, timeInterval: TimeInterval) -> SelectionRules.RangeSelection {
        let interval = datePickerMode == .range ? timeInterval : 0
        let proposed = SelectionRules.range(dateValue: dateValue, timeInterval: interval, allowed: allowed)
        guard let delegate, !isAskingDelegate else { return proposed }
        var proposedDate = proposed.dateValue
        var proposedInterval = proposed.timeInterval
        isAskingDelegate = true
        delegate.datePicker(self, validateProposedDateValue: &proposedDate, timeInterval: &proposedInterval)
        isAskingDelegate = false
        return SelectionRules.range(
            dateValue: proposedDate, timeInterval: datePickerMode == .range ? proposedInterval : 0, allowed: allowed)
    }

    private func applyModel() {
        let elements = datePickerElements
        let showsTime = !elements.isDisjoint(with: .hourMinuteSecond)
        var model = graphical.model
        model.date = selection.dateValue
        model.timeInterval = selection.timeInterval
        // With no element at all the control still shows the days, so it is never empty.
        model.showsDate = !elements.isDisjoint(with: .yearMonthDay) || !showsTime
        model.showsTime = showsTime
        model.showsSeconds = elements.contains(.hourMinuteSecond)
        model.selectsRange = datePickerMode == .range
        model.allowed = allowed
        model.calendar = resolvedCalendar
        model.locale = locale ?? resolvedCalendar.locale ?? .current
        graphical.model = model
        invalidateIntrinsicContentSize()
        needsLayout = true
    }

    private func applyAppearance() {
        // shortcut: every style shows the graphical view, upgrade when the text field with its
        // stepper exists (issue #3).
        graphical.isBezeled = isBezeled
        needsDisplay = true
    }
}
