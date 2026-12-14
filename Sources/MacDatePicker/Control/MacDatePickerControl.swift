import AppKit
import MacDatePickerKit

/// A date and time picker with the parameters of `NSDatePicker`.
///
/// Replace `NSDatePicker` with this class and keep the same properties, target and action. The
/// style, mode and element types are AppKit's own, so existing values pass through unchanged.
///
/// Its Objective-C name is `MacDatePickerControl`, with no module, as an AppKit class has a fixed
/// name: an archive, a nib and `NSClassFromString(_:)` find it under that name.
@objc(MacDatePickerControl)
open class MacDatePickerControl: NSControl {
    // MARK: Appearance

    /// The style of the control. The default is the native default, a text field with a stepper.
    open var datePickerStyle: NSDatePicker.Style = .textFieldAndStepper {
        didSet { if datePickerStyle != oldValue { applyAppearance() } }
    }

    /// Whether the control draws its surface and outline. The control has one frame at a time, as
    /// natively: turning the bezel on or off turns `isBordered` off.
    open var isBezeled: Bool {
        get { frameKind == .bezel }
        set { frameKind = newValue ? .bezel : .none }
    }

    /// Whether the text styles draw a plain border in place of the bezel. The control has one
    /// frame at a time, as natively: turning the border on or off turns `isBezeled` off.
    open var isBordered: Bool {
        get { frameKind == .border }
        set { frameKind = newValue ? .border : .none }
    }

    /// The one frame the control draws. `NSDatePicker` never reads both of its switches as on.
    private enum FrameKind { case bezel, border, none }
    private var frameKind = FrameKind.bezel {
        didSet { applyAppearance() }
    }

    /// Whether the text styles fill their background with `backgroundColor` when they have no
    /// bezel. Off by default, as natively.
    open var drawsBackground = false {
        didSet { applyAppearance() }
    }

    /// The background of the text styles.
    open var backgroundColor: NSColor = PickerStyle.Color.surface {
        didSet { applyAppearance() }
    }

    /// The colour of the text of the text styles. The `textColor` binding sets it.
    @objc open var textColor: NSColor = PickerStyle.Color.controlText {
        didSet { applyAppearance() }
    }

    /// The colour of the selection: the selected day, a range, the clock's hub and the selected
    /// segment of the field. `nil`, the default, is the system accent colour, as natively.
    /// SwiftUI's `tint(_:)` sets it for a `MacDatePicker`.
    open var tintColor: NSColor? {
        didSet {
            let parts: [PickerPartView?] = [madeGraphical?.monthView, madeGraphical?.clockView, field]
            for part in parts { part?.tint = tintColor }
            overlay.tint = tintColor
        }
    }

    /// Whether a text style shows the graphical calendar in a pop-up while a day, month or year
    /// segment is selected. Off by default, as natively.
    ///
    /// Escape, in the field or in the calendar, closes the pop-up, keeps the value and leaves
    /// the keys with the field. A click outside the pop-up and the control, in any window of the
    /// app, closes it too and keeps the value, as a popover closes on a click outside it. The
    /// pop-up opens again when the person selects a segment.
    open var presentsCalendarOverlay = false {
        didSet { updateOverlay() }
    }

    /// The font of the text styles. Its size sets the size of the field; `nil` gives the system
    /// font, as natively. The graphical style ignores it.
    open override var font: NSFont? {
        get { field.font }
        set {
            field.font = newValue ?? PickerStyle.Font.field
            sizeChanged()
        }
    }

    /// The control size. In the text styles it changes only the stepper, as natively; the text
    /// follows `font`. In SwiftUI, `controlSize(_:)` sets both this and `font`, to the system font
    /// of that size, as SwiftUI's `DatePicker` does. At the large and extra large sizes the field
    /// beside the stepper is drawn one point past the control's frame above and below, as the
    /// native field in a window, so a parent that clips to the frame cuts those two lines.
    open override var controlSize: NSControl.ControlSize {
        get { stepper.controlSize }
        set {
            stepper.controlSize = newValue
            sizeChanged()
        }
    }

    // MARK: Range of the selection

    /// Whether the control selects one date or a range of dates.
    open var datePickerMode: NSDatePicker.Mode = .single {
        didSet { if datePickerMode != oldValue { storeAgain() } }
    }

    /// The parts of a date the control shows and edits.
    open var datePickerElements: NSDatePicker.ElementFlags = [.yearMonthDay, .hourMinuteSecond] {
        didSet { if datePickerElements != oldValue { applyModel() } }
    }

    /// The calendar of the control. `nil` uses the person's current calendar.
    open var calendar: Calendar? {
        didSet { applyModel() }
    }

    /// The locale of the control. `nil` uses the person's current locale.
    ///
    /// A 12-hour or 24-hour clock that the person's system setting forces applies to every
    /// locale, as natively. ``MacDatePickerFieldFormat/hourCycle`` wins over it.
    open var locale: Locale? {
        didSet { applyModel() }
    }

    /// The time zone of the control. `nil` uses the calendar's time zone.
    open var timeZone: TimeZone? {
        didSet { applyModel() }
    }

    // MARK: Value

    /// The selected date, or the start of the selected range. A value outside `minDate` and
    /// `maxDate` moves to the nearest allowed date. With a `minuteInterval` it reads rounded down
    /// to the interval while `roundsToMinuteInterval` is on.
    ///
    /// It is key-value observing compliant, as natively: an observer is told once for each
    /// change of the value read, by code, by the person, or by a change of `minuteInterval`,
    /// `roundsToMinuteInterval`, a limit or the calendar that moves the value read.
    @objc open dynamic var dateValue: Date {
        get { valueRead.dateValue }
        set { store(dateValue: newValue, timeInterval: selection.timeInterval) }
    }

    /// The seconds from `dateValue` to the end of the range. Zero unless the mode is a range in
    /// the `native` kind. Key-value observing compliant, as `dateValue`.
    @objc open dynamic var timeInterval: TimeInterval {
        get { valueRead.timeInterval }
        set { store(dateValue: selection.dateValue, timeInterval: newValue) }
    }

    /// The earliest date the control allows. `nil` sets no limit. Key-value observing compliant,
    /// and the `minValue` binding sets it.
    @objc open dynamic var minDate: Date? {
        didSet { limitsChanged() }
    }

    /// The latest date the control allows. `nil` sets no limit. Key-value observing compliant,
    /// and the `maxValue` binding sets it.
    @objc open dynamic var maxDate: Date? {
        didSet { limitsChanged() }
    }

    /// Checks each change, attempted by the person or set in code, as the native control's does.
    open weak var delegate: (any MacDatePickerDelegate)?

    // MARK: Cocoa bindings

    /// The value as an object, which the `value` binding reads and writes: the date, as natively.
    /// A model's date reaches the control when it changes, and a change the person makes reaches
    /// the model once, with the action. A value that is no date changes nothing, as natively,
    /// so a model without a date needs the binding's null placeholder; in the `optionalDate`
    /// kind it is `selectedDate`, and no value clears the date. In the `duration` kind it is
    /// `duration`, as a number of seconds.
    open override var objectValue: Any? {
        get { extras.kind == .duration ? duration : selectedDate }
        set {
            if extras.kind == .duration {
                if let seconds = newValue as? TimeInterval { duration = seconds }
            } else if let date = newValue as? Date {
                selectedDate = date
            } else if extras.kind == .optionalDate {
                selectedDate = nil
            }
        }
    }

    /// The bindings of `NSDatePicker`: those of every control, and `minValue`, `maxValue` and
    /// `textColor`.
    nonisolated public override var exposedBindings: [NSBindingName] {
        let own: [NSBindingName] = [.minValue, .maxValue, .textColor]
        let inherited = super.exposedBindings
        return inherited + own.filter { !inherited.contains($0) }
    }

    /// The names the `minValue` and `maxValue` bindings set by key-value coding.
    @objc private var minValue: Date? {
        get { minDate }
        set { minDate = newValue }
    }

    @objc private var maxValue: Date? {
        get { maxDate }
        set { maxDate = newValue }
    }

    /// The Objective-C names of the values whose observers the control tells itself.
    private nonisolated static let dateValueKey = "dateValue"
    private nonisolated static let timeIntervalKey = "timeInterval"
    private nonisolated static let selectedElementKey = "selectedElement"
    private nonisolated static let durationKey = "duration"

    /// The control tells the observers of these values itself, once for each real change, so
    /// that a change by the person and a change by code are told the same way.
    nonisolated public override class func automaticallyNotifiesObservers(forKey key: String) -> Bool {
        ![dateValueKey, timeIntervalKey, selectedElementKey, durationKey].contains(key)
            && super.automaticallyNotifiesObservers(forKey: key)
    }

    /// Stores the selection and tells the key-value observers of each value read that changed.
    private func setSelection(_ stored: SelectionRules.RangeSelection) {
        selection = stored
        noteValuesRead()
    }

    /// What `dateValue` and `timeInterval` read, as their observers were last told.
    private var valueRead: (dateValue: Date, timeInterval: TimeInterval) = (.now, 0)

    /// Reads `dateValue` and `timeInterval` again from the selection, the interval, the rounding,
    /// the limits, the calendar and the kind, and tells the observers of each one that changed,
    /// once, and of none that did not (#62).
    private func noteValuesRead() {
        var date = selection.dateValue
        if interval != .standard {
            let calendar = resolvedCalendar
            date = interval.rounding(date, rounds: roundsToMinuteInterval, allowed: allowed, calendar: calendar)
        }
        let read = (dateValue: date, timeInterval: extras.kind == .native ? selection.timeInterval : 0)
        var changed: [String] = []
        if read.dateValue != valueRead.dateValue { changed.append(Self.dateValueKey) }
        if read.timeInterval != valueRead.timeInterval { changed.append(Self.timeIntervalKey) }
        changed.forEach(willChangeValue(forKey:))
        valueRead = read
        changed.reversed().forEach(didChangeValue(forKey:))
    }

    // MARK: Extensions from the iOS controls, each off by default

    /// The step between the minutes the control offers, as `UIDatePicker.minuteInterval`: a
    /// divisor of 60 from 1 to 30. The default of 1 is the native behaviour. Any other value is
    /// ignored and the interval stays as it was, as on iOS.
    ///
    /// The minute segment of the field, the stepper and the keys step by the interval, and the
    /// minute hand of the clock stops on it while it is dragged.
    open var minuteInterval: Int {
        get { interval.minutes }
        set {
            let wanted = MinuteInterval(newValue)
            guard wanted.minutes == newValue, wanted != interval else { return }
            interval = wanted
            storeDuration(seconds)
            applyModel()
        }
    }

    /// Whether `dateValue` reads rounded down to the `minuteInterval`, as
    /// `UIDatePicker.roundsToMinuteInterval`. On by default, with no effect while the interval is 1.
    ///
    /// The rounding is done when the value is read: the date that was set is kept, so a later
    /// change of the interval or of this switch loses nothing. The seconds are kept, the hour and
    /// the day never move, and the value never goes below `minDate`.
    open var roundsToMinuteInterval = true {
        didSet { if roundsToMinuteInterval != oldValue { applyModel() } }
    }

    private var interval = MinuteInterval.standard

    /// Decides which days the person can select, as the `canSelectDate` methods of
    /// `UICalendarView`'s selection delegates. `nil`, the default, refuses no day.
    ///
    /// It is called with the first instant of a day inside `minDate` and `maxDate`, once for each
    /// day the month shows, and the answers are kept until another month is shown or the rule is
    /// set again. The month draws a refused day dimmed, a press on it does nothing, the arrow
    /// keys go past it, and assistive technology reads it as unavailable. Code may still set any
    /// date, and a refused day that is selected stays selected, both as on iOS. The text field
    /// does not ask the rule.
    open var canSelectDate: (@MainActor (Date) -> Bool)? {
        didSet { applyDayRules() }
    }

    /// What the month of the graphical style selects. The default, `native`, follows
    /// `datePickerMode`; the other kinds are those of `UICalendarView`.
    ///
    /// `dateValue` keeps its native meaning in every kind: it is the day the person last picked
    /// or moved to with the keys, at the time of day it had, and the action is sent when it or
    /// the kind's own value changes. `timeInterval` is 0 in the kinds other than `native`. The
    /// text styles show `dateValue`, and in the `optionalDate` kind they show `selectedDate`,
    /// which can be absent.
    open var selectionKind: MacDatePickerSelectionKind {
        get { extras.kind }
        set {
            extras.kind = newValue
            applyAppearance()
        }
    }

    /// The date of the `optionalDate` kind, or `nil` when no date is selected, as
    /// `UICalendarSelectionSingleDate.selectedDate`. Setting `nil` clears the selection and keeps
    /// `dateValue`; setting a date sets `dateValue`. In the other kinds it reads `dateValue`.
    ///
    /// The person clears it with Delete or forward Delete in the month, as in a Mac field, and
    /// assistive technology has the Delete action on the selected day.
    ///
    /// The text styles show it too. Without a date each segment shows dashes, one for each of
    /// its digits, and the field keeps its size. Forward Delete clears the date at once. Delete
    /// removes the last digit of the selected segment, as natively, and clears the date when the
    /// segment has no digit left or is not written in digits. A step, a typed value or a day
    /// picked in the calendar overlay starts from today, moved inside `minDate` and `maxDate`:
    /// the first step gives that date, and a typed value replaces its segment of it.
    /// A new `minDate` or `maxDate` that leaves the date outside clears it, as on iOS.
    open var selectedDate: Date? {
        get { extras.kind == .optionalDate && extras.isEmpty ? nil : dateValue }
        set {
            extras.isEmpty = newValue == nil
            if let newValue { dateValue = newValue } else { applyModel() }
        }
    }

    /// The days of the `multipleDates` kind, each as the era, year, month and day of the control's
    /// calendar, as SwiftUI's `MultiDatePicker` holds them. The month picks them as a Mac list
    /// picks its rows: a click selects only that day, Command with a click adds or removes a day,
    /// and Shift with a click adds every day from the last picked day to it. Space or Return adds
    /// or removes the focused day.
    ///
    /// Each day is kept once, and a day outside `minDate` and `maxDate` is removed, when it is set
    /// and when a limit changes. A day that `canSelectDate` refuses stays when code sets it.
    ///
    /// Only the era, year, month and day of a given day count, and its leap month. The days read
    /// back in one form: those four components, with `isLeapMonth` set only in a leap month. So a
    /// day read with `Calendar.dateComponents(_:from:)` and a day written by hand are the same.
    open var selectedDates: Set<DateComponents> {
        get { extras.days.days }
        set {
            let days = DaySelection.Days(newValue, calendar: resolvedCalendar)
            guard days != extras.days else { return }
            extras.days = days
            removeSelectedDatesOutsideLimits()
            applyModel()
        }
    }

    /// The week of the `weekOfYear` kind: the week that holds `dateValue`, as the era, the week of
    /// the year and the year for that week, as `UICalendarSelectionWeekOfYear` reads back.
    ///
    /// Setting it moves `dateValue` to the first day of that week, unless `dateValue` is already
    /// in it. A year, month and day name the week of that day, and a week number the year lacks
    /// is normalised by the calendar.
    open var selectedWeekOfYear: DateComponents {
        get {
            let calendar = resolvedCalendar
            var week = calendar.dateComponents([.era, .weekOfYear, .yearForWeekOfYear], from: dateValue)
            week.calendar = calendar
            return week
        }
        set {
            let calendar = resolvedCalendar
            guard let day = calendar.date(from: newValue) else { return }
            let week = DaySelection.Week(containing: day, calendar: calendar)
            if week != DaySelection.Week(containing: selection.dateValue, calendar: calendar) { dateValue = day }
        }
    }

    /// Whether the text styles take Copy, Paste and Cut: Command with C, V and X, the app's Edit
    /// menu and a context menu on the field. On by default, unlike the other capabilities that
    /// neither native control has: they change nothing until the person asks for them.
    ///
    /// Copy writes the date as text, as the field shows it. Paste reads a text in that format or
    /// in ISO 8601 (`2026-12-08` or `2026-12-08T14:30:00Z`) and changes only the parts the field
    /// shows; the date is moved inside `minDate` and `maxDate`, the delegate is asked, and the
    /// action is sent when the value changed. A text that is no date changes nothing and the
    /// system's alert sound plays. Cut copies and clears, so it exists only in the
    /// `optionalDate` kind. No pasteboard type for a date exists, so only text is written.
    open var allowsCopyAndPaste = true {
        didSet { field.allowsPasteboard = allowsCopyAndPaste }
    }

    /// Whether each change the person makes can be undone and redone, with Command-Z,
    /// Shift-Command-Z and the app's Edit menu, on the responder chain's `undoManager`, as
    /// `NSTextView.allowsUndo`. Off by default, as that property of a text view made in code, and
    /// as every capability the native control lacks.
    ///
    /// A committed segment value, a step, Cut, Paste, Delete, a picked day and a moved hand are
    /// each one step, with the value before the change; a held stepper press and a drag are one
    /// step. Undo sets the value back, tells the key-value observers and sends the action, and
    /// Redo sets it again. A value set in code registers nothing, as Apple's controls do.
    public var allowsUndo = false

    /// How the text styles write the date where the native layout is not what the app wants:
    /// leading zeros, a weekday, the clock of the hour, or the year alone. `nil`, the default, is
    /// exactly the native layout, and the graphical style ignores it.
    ///
    /// Neither native control has it: `NSDatePicker` ignores its `formatter` for display. The
    /// order, the separators and the words stay those of the locale, every segment stays
    /// editable, and a step or a typed value means what it means without a format.
    open var fieldFormat: MacDatePickerFieldFormat? {
        didSet { if fieldFormat != oldValue { applyModel() } }
    }

    // MARK: Duration, an extension

    /// The length of time of the `duration` kind, in seconds: what `selectionKind = .duration`
    /// shows and edits as hours, minutes and seconds in the field, with no date and no AM or PM.
    /// Neither native control has it on the Mac.
    ///
    /// It is kept from 0 to `maxDuration`, on a whole second, with its minutes on the
    /// `minuteInterval`. A step carries into the next larger part and stops at 0 and at
    /// `maxDuration`. The action is sent once for each change the person makes, and none for a
    /// value set in code. It is key-value observing compliant, and the `value` binding reads and
    /// writes it in the `duration` kind. The delegate, `minDate` and `maxDate` are for dates and
    /// take no part.
    @objc open dynamic var duration: TimeInterval {
        get { seconds }
        set {
            storeDuration(newValue)
            applyModel()
        }
    }

    /// The longest `duration` the control allows: 23 hours 59 minutes 59 seconds by default, and
    /// at most 9,999 hours 59 minutes 59 seconds. A value that is no number of 0 or more gives the
    /// default. A longer `duration` moves down to it.
    open var maxDuration: TimeInterval {
        get { longest }
        set {
            longest = DurationField(longest: newValue).longest
            storeDuration(seconds)
            applyModel()
        }
    }

    private var seconds: TimeInterval = 0
    private var longest = defaultMaxDuration
    /// The `maxDuration` of a new control.
    static let defaultMaxDuration = DurationField.defaultLongest

    /// The duration as the field shows it, inside its limits.
    private func durationRule(of seconds: TimeInterval) -> DurationField {
        DurationField(seconds: seconds, longest: longest, interval: interval, locale: resolvedLocale)
    }

    /// Stores a duration inside its limits and tells the key-value observers of a real change.
    @discardableResult
    private func storeDuration(_ wanted: TimeInterval) -> Bool {
        let stored = durationRule(of: wanted).duration
        guard stored != seconds else { return false }
        willChangeValue(forKey: Self.durationKey)
        seconds = stored
        didChangeValue(forKey: Self.durationKey)
        return true
    }

    // MARK: Selected segment, an extension

    /// The segment of the field that is selected: the one the keys, the stepper and typed digits
    /// change. `nil` in the graphical style, which has no segments.
    ///
    /// Neither native control has it. A text style always has a selected segment, the first in
    /// reading order until another is selected, and marks it only while the field has the
    /// focus, as natively. So a form opens ready to type the day with `selectedElement = .day`
    /// and `window.makeFirstResponder(control)`, in either order.
    ///
    /// Setting a segment the field does not show, or `nil`, changes nothing. An observer of the
    /// key `selectedElement` is told once for each change, by code, by the person or because the
    /// field no longer shows the segment; the observed value is the raw value as a number.
    open var selectedElement: MacDatePickerElement? {
        get { isGraphical ? nil : field.selectedPart.flatMap(MacDatePickerElement.init) }
        set {
            guard !isGraphical, let part = newValue?.part, field.source.parts.contains(part) else { return }
            isSelectingByCode = true
            field.select(part)
            isSelectingByCode = false
        }
    }

    /// Called with the selected segment when the person selects another one, with the pointer,
    /// the keys or assistive technology. A segment selected by code calls nothing.
    open var selectedElementDidChange: (@MainActor (MacDatePickerElement) -> Void)?

    private var isSelectingByCode = false
    /// The selected segment as the observers were last told.
    private var observedElement: MacDatePickerElement?

    /// The selected segment for key-value coding and observing, under the key `selectedElement`,
    /// as the raw value of the element.
    @objc(selectedElement) var selectedElementValue: NSNumber? {
        get { observedElement.map { NSNumber(value: $0.rawValue) } }
        set { selectedElement = newValue.flatMap { MacDatePickerElement(rawValue: $0.intValue) } }
    }

    /// Tells the observers, and the app when the person made the change, that another segment
    /// is selected.
    private func noteSelectedElement(byPerson: Bool = false) {
        let current = selectedElement
        guard current != observedElement else { return }
        willChangeValue(forKey: Self.selectedElementKey)
        observedElement = current
        didChangeValue(forKey: Self.selectedElementKey)
        if byPerson, let current { selectedElementDidChange?(current) }
    }

    private var extras = SelectionExtension()
    /// The present instant: the one source of today, which the month marks, and of the date a
    /// field with no date starts from. A test sets it
    /// ([#47](https://github.com/martonpaulo/MacDatePicker/issues/47)).
    var now: () -> Date = { .now } {
        didSet { applyModel() }
    }

    private func removeSelectedDatesOutsideLimits() {
        guard allowed != nil, !extras.days.days.isEmpty else { return }
        let calendar = resolvedCalendar
        let limits = DayAvailability(allowed: allowed)
        extras.days = DaySelection.Days(
            extras.days.days.filter { day in
                calendar.date(from: day).map { limits.isSelectable($0, calendar: calendar) } ?? false
            }, calendar: calendar)
    }

    /// Gives the mark the month draws under a day number, as the decorations of `UICalendarView`.
    /// `nil`, the default, draws no mark and leaves the day numbers where they are.
    ///
    /// It is called with the first instant of a day, once for each day the month shows, and the
    /// answers are kept, so a new selection or a redraw asks nothing. Another month asks for its
    /// own days; `reloadDayMarks(for:)` asks again for the days whose marks changed.
    open var dayMark: (@MainActor (Date) -> MacDatePickerMark?)? {
        didSet { applyDayRules() }
    }

    /// Asks `dayMark` again for the days of the dates given and draws only those days again, as
    /// `UICalendarView.reloadDecorations(forDateComponents:animated:)`.
    open func reloadDayMarks(for dates: [Date]) {
        madeGraphical?.monthView.reloadMarks(for: dates)
        overlay.monthView?.reloadMarks(for: dates)
    }

    /// Whether a click on the month title opens a menu to jump to a month and year inside
    /// `minDate` and `maxDate`: the Mac form of the month and year wheels of the iOS calendar. Off
    /// by default. The title then shows the symbol of a pop-up button, and the Space key opens
    /// the menu of a focused month, as it opens a focused pop-up button, except in the
    /// `multipleDates` kind, where Space adds or removes the focused day.
    ///
    /// It applies to the month of the graphical style and to the calendar overlay of the text
    /// styles, which is the same calendar, as on iOS.
    ///
    /// A jump changes the month shown and keeps the selection, as the arrows do. For a field of
    /// a month and a year alone, set `datePickerElements` to `.yearMonth` in a text style.
    ///
    /// The month and the year of the title are two pop-up buttons, each a flat list that opens
    /// with the checked item over its part, as `NSPopUpButton` opens.
    open var allowsMonthYearJump = false {
        didSet {
            madeGraphical?.monthView.model.jumps = allowsMonthYearJump
            overlay.jumps = allowsMonthYearJump
        }
    }

    // MARK: Visible month, an extension

    /// The month the graphical style shows, as `UICalendarView.visibleDateComponents`: its era,
    /// year and month in the control's calendar, with that calendar.
    ///
    /// Setting it shows that month and keeps the selection, as the arrows do. A day in the
    /// components is ignored, components of another calendar are converted, and components with
    /// no year and month change nothing. A month outside `minDate` and `maxDate` shows the
    /// nearest allowed month, where `UICalendarView` raises an exception. A date set in code shows
    /// its own month, as natively.
    open var visibleDateComponents: DateComponents {
        get {
            MonthNavigation.visibleDateComponents(
                of: graphical.monthView.model.displayedMonth, calendar: resolvedCalendar)
        }
        set {
            guard let month = MonthNavigation.month(named: newValue, allowed: allowed, calendar: resolvedCalendar)
            else { return }
            isShowingMonthByCode = true
            graphical.monthView.model.displayedMonth = month
            isShowingMonthByCode = false
        }
    }

    /// Called with ``visibleDateComponents`` after the person shows another month in the
    /// graphical style: with the arrows, the today button, the jump, the keys or a day of another
    /// month. A month shown by code calls nothing, as
    /// `UICalendarViewDelegate.calendarView(_:didChangeVisibleDateComponentsFrom:)` and as
    /// ``selectedElementDidChange``.
    open var visibleDateComponentsDidChange: (@MainActor (DateComponents) -> Void)?

    /// The value of the SwiftUI binding of the visible month that the control last showed or
    /// wrote, or `nil` with no binding. A binding that still holds it is not shown again, so a
    /// month that a date set in code showed stays until the binding is written with it (#169).
    var visibleMonthOfBinding: DateComponents?

    /// Whether the month the graphical style shows changes because of code, not the person.
    private var isShowingMonthByCode = false
    /// Whether the control is storing a change the person made.
    private var isStoringPersonsChange = false

    /// Whether a click on the selected day of the `optionalDate` kind clears the date, as a
    /// second tap does on `UICalendarView` when its single-date delegate lets `nil` be selected.
    /// Off by default, as there: a click on the selected day then changes nothing. The click
    /// sends the action once. Delete clears the date either way, and in the other kinds the
    /// switch does nothing.
    public var allowsDeselectingDate = false {
        didSet { madeGraphical?.monthView.model.deselects = allowsDeselectingDate }
    }

    private var dayRules: MonthView.DayRules { MonthView.DayRules(canSelect: canSelectDate, mark: dayMark) }

    private func applyDayRules() {
        let rules = dayRules
        madeGraphical?.monthView.dayRules = rules
        overlay.dayRules = rules
    }

    // MARK: Focus

    open override var acceptsFirstResponder: Bool { isEnabled }

    /// Focus given to the control goes to the part that takes keys: the field, or the month, or
    /// the clock when the control shows no date.
    open override func becomeFirstResponder() -> Bool {
        let part: NSView
        if !isGraphical {
            part = field
        } else {
            part = graphical.monthView.isHidden ? graphical.clockView : graphical.monthView
        }
        return window?.makeFirstResponder(part) ?? false
    }

    // MARK: State

    // Each starts at now; `setUp()` then gives every part the control's one value.
    private var selection = SelectionRules.range(dateValue: .now, timeInterval: 0)
    /// The view of the graphical style, once it is made.
    private(set) var madeGraphical: GraphicalPickerView?
    /// The view of the graphical style: the month and the clock. It is made the first time the
    /// style shows it or a caller reads it, so a control in a text style never builds a month and
    /// a clock it does not show (#61).
    var graphical: GraphicalPickerView { madeGraphical ?? makeGraphical() }
    let field = DateFieldView(
        source: DateFieldSource(
            model: DateFieldView.Model(date: .now, elements: [], calendar: .current, locale: .current)))
    let stepper = StepperView()
    let overlay = CalendarOverlay()

    public override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setUp()
    }

    /// Builds the control from a nib or an archive with the default values, as for a control made
    /// in code. The archive holds what `NSControl` stores, such as the frame, the tag and the
    /// enabled state; the date picker's own properties are set in code after loading.
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        setUp()
    }

    /// Archives what `NSControl` stores, without the parts the control draws with: they are made
    /// again when the archive is read.
    open override func encode(with coder: NSCoder) {
        let parts = subviews
        subviews = []
        super.encode(with: coder)
        subviews = parts
    }

    /// Makes the view of the graphical style with every setting the control holds, below the
    /// field, as the first part.
    private func makeGraphical() -> GraphicalPickerView {
        let view = GraphicalPickerView(
            model: GraphicalPickerView.Model(
                date: dateValue, today: now(), calendar: resolvedCalendar, locale: resolvedLocale))
        madeGraphical = view
        view.monthView.onDisplayedMonthChange = { [weak self] in self?.displayedMonthChanged() }
        view.onChange = { [weak self, unowned view] date, timeInterval in
            guard let self else { return }
            let before = undoState
            // The month has already toggled a day or cleared the date.
            let previous = extras
            extras = view.model.extras
            personChanged(date: date, timeInterval: timeInterval, always: extras != previous, from: before)
        }
        view.monthView.model.jumps = allowsMonthYearJump
        view.monthView.model.deselects = allowsDeselectingDate
        view.monthView.dayRules = dayRules
        view.monthView.tint = tintColor
        view.clockView.tint = tintColor
        view.isEnabled = isEnabled
        view.isBezeled = isBezeled
        view.isHidden = !isGraphical
        addSubview(view, positioned: .below, relativeTo: field)
        applyGraphicalModel()
        return view
    }

    private func setUp() {
        addSubview(field)
        addSubview(stepper)
        // In range mode the field steps the start and the length stays, as natively.
        let changeDate: (Date) -> Void = { [weak self] date in
            guard let self else { return }
            let before = undoState
            // A date for a field that had none is a change, whatever the date.
            let fills = field.source.isEmpty
            if fills { extras.isEmpty = false }
            personChanged(date: date, timeInterval: selection.timeInterval, always: fills, from: before)
        }
        field.onClear = { [weak self] in
            guard let self else { return }
            let before = undoState
            extras.isEmpty = true
            applyModel()
            registerUndo(from: before)
            sendAction(action, to: target)
        }
        field.onChange = { [weak self] value in
            guard let self else { return }
            switch value {
            case .date(let date): changeDate(date)
            case .duration(let seconds):
                let before = undoState
                let changed = storeDuration(seconds)
                applyModel()
                guard changed else { return }
                registerUndo(from: before)
                sendAction(action, to: target)
            }
        }
        overlay.onSelect = changeDate
        field.onCancel = { [weak self] in self?.dismissOverlay() ?? false }
        overlay.onCancel = { [weak self] in _ = self?.dismissOverlay() }
        overlay.owner = self
        overlay.onOutsideClick = { [weak self] in self?.closeOverlayForOutsideClick() }
        field.onSelectionChange = { [weak self] in
            guard let self else { return }
            // Another segment, a press or the focus coming back shows the overlay again.
            isOverlayDismissed = false
            updateOverlay()
            noteSelectedElement(byPerson: !isSelectingByCode)
        }
        stepper.onStep = { [weak self] step in self?.field.step(step) }
        overlay.onLeave = { [weak self] forward in self?.leaveOverlay(forward: forward) }
        NotificationCenter.default.addObserver(
            self, selector: #selector(applicationResignedActive(_:)), name: NSApplication.didResignActiveNotification,
            object: nil)
        NotificationCenter.default.addObserver(
            self, selector: #selector(calendarDayChanged(_:)), name: .NSCalendarDayChanged, object: nil)
        applyModel()
        applyAppearance()
    }

    /// The calendar day changed while the control lives, such as at midnight: the month and the
    /// overlay mark the new today. The system can post it on any thread.
    @objc nonisolated private func calendarDayChanged(_ notification: Notification) {
        guard Thread.isMainThread else {
            Task { @MainActor in self.applyModel() }
            return
        }
        MainActor.assumeIsolated { self.applyModel() }
    }

    open override var isFlipped: Bool { true }

    open override var isEnabled: Bool {
        didSet {
            madeGraphical?.isEnabled = isEnabled
            field.isEnabled = isEnabled
            stepper.isEnabled = isEnabled
            updateOverlay()
        }
    }

    /// A duration is a field in every style: it has no month and no clock.
    private var isGraphical: Bool { datePickerStyle == .clockAndCalendar && extras.kind != .duration }
    private var showsStepper: Bool { datePickerStyle != .textField && !isGraphical }

    /// The native fitting size of each text style: the field alone, or the field beside the room
    /// of the stepper, as high as the higher of the two.
    private var fittedSize: NSSize {
        if isGraphical { return graphical.intrinsicContentSize }
        let fieldSize = field.intrinsicContentSize
        guard showsStepper else { return fieldSize }
        let cell = FieldMetrics.stepperCell(for: controlSize)
        return CGSize(width: fieldSize.width + cell.width, height: max(fieldSize.height, cell.height))
    }

    /// The stepper style has the native alignment insets, so a layout lines it up and sizes it as
    /// the native control: Auto Layout and SwiftUI place its alignment rectangle (#38).
    open override var alignmentRectInsets: NSEdgeInsets {
        guard showsStepper else { return NSEdgeInsetsZero }
        return PickerStyle.Stepper.alignmentInsets(for: controlSize, rightToLeft: field.source.isRightToLeft)
    }

    /// The fitting size inside the alignment insets, as the native control reports it.
    open override var intrinsicContentSize: NSSize {
        let size = fittedSize
        let insets = alignmentRectInsets
        return CGSize(
            width: size.width - insets.left - insets.right, height: size.height - insets.top - insets.bottom)
    }

    open override var fittingSize: NSSize { fittedSize }

    open override func sizeToFit() {
        setFrameSize(fittedSize)
    }

    open override func layout() {
        super.layout()
        if let madeGraphical { madeGraphical.frame = CGRect(origin: .zero, size: madeGraphical.intrinsicContentSize) }
        // The stepper is on the trailing side of the locale, whatever the layout direction, as
        // natively. The field takes the rest of the width and keeps its own height.
        let rightToLeft = field.source.isRightToLeft
        let cellWidth = showsStepper ? FieldMetrics.stepperCell(for: controlSize).width : 0
        let size = FieldMetrics.stepperSize(for: controlSize)
        // Beside a higher stepper the field passes the stepper by a point above and below, as
        // natively at the large sizes, and its text stays centred. Beside a lower one it stands
        // on the bottom edge of the fitted control, as the native field does (#144). A higher
        // frame keeps the fitted control centred.
        let ownHeight = field.intrinsicContentSize.height
        let grows = showsStepper && size.height > ownHeight
        let fieldHeight = grows ? size.height + FieldMetrics.fieldPastStepper * 2 : ownHeight
        let fitted = fittedSize.height
        let onBottomEdge = top(centering: fitted) + fitted - fieldHeight
        field.frame = CGRect(
            x: rightToLeft ? cellWidth : 0, y: max(top(centering: fieldHeight), onBottomEdge),
            width: max(bounds.width - cellWidth, 0), height: fieldHeight)
        // Without the bezel the stepper moves the gap's width toward the field.
        let gap = isBezeled ? FieldMetrics.stepperGap : 0
        stepper.frame = CGRect(
            x: rightToLeft ? cellWidth - gap - size.width : bounds.maxX - cellWidth + gap,
            y: top(centering: size.height), width: size.width, height: size.height)
    }

    /// The top of a part centred on the control's line, on a whole point.
    private func top(centering height: CGFloat) -> CGFloat {
        ((bounds.height - height) / 2).rounded(.down)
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

    /// A limit changed: an optional date outside the new limits becomes empty, the selected days
    /// outside them are removed, and the stored value is checked again.
    private func limitsChanged() {
        if extras.kind == .optionalDate, !(allowed?.contains(selection.dateValue) ?? true) { extras.isEmpty = true }
        removeSelectedDatesOutsideLimits()
        storeAgain()
    }

    /// Checks the stored value again, after a limit or the mode changed.
    private func storeAgain() {
        store(dateValue: selection.dateValue, timeInterval: selection.timeInterval)
    }

    /// Stores a value set in code: clamped, checked by the delegate as the native control does,
    /// with no interval outside range mode, and no action sent.
    private func store(dateValue: Date, timeInterval: TimeInterval) {
        let stored = validated(dateValue: dateValue, timeInterval: timeInterval)
        guard stored != selection else { return applyModel() }
        setSelection(stored)
        applyModel()
    }

    /// A change the person made: clamp, ask the delegate, store, register the undo step, then
    /// send the action when the value really changed.
    /// - Parameters:
    ///   - always: Whether a value of a selection kind changed, so the action is due.
    ///   - before: What the person could change, before the change.
    private func personChanged(date: Date, timeInterval: TimeInterval, always: Bool, from before: UndoState) {
        let previous = selection
        isStoringPersonsChange = true
        setSelection(validated(dateValue: date, timeInterval: timeInterval))
        applyModel()
        isStoringPersonsChange = false
        registerUndo(from: before)
        if always || selection != previous { sendAction(action, to: target) }
    }

    // MARK: Undo

    /// What a change the person makes can change, as an undo step keeps it (#85).
    var undoState: UndoState { UndoState(selection: selection, extras: extras, seconds: seconds) }

    /// The press or drag that registered the last undo step, so that its later changes join it.
    var lastUndoGesture: UndoGesture?

    /// Sets back what an undo or redo step kept, and tells the key-value observers.
    func restore(_ state: UndoState) {
        extras = state.extras
        setSelection(state.selection)
        storeDuration(state.seconds)
        applyModel()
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

    /// Brings the part the style shows up to date. The other part is brought up to date when the
    /// style shows it, so a change pays for one part.
    private func applyModel() {
        noteValuesRead()
        // A month that a change of the value shows is the person's when the person changed it.
        let wasByCode = isShowingMonthByCode
        isShowingMonthByCode = !isStoringPersonsChange
        defer { isShowingMonthByCode = wasByCode }
        let before = intrinsicContentSize
        if isGraphical { applyGraphicalModel() } else { applyFieldModel() }
        updateOverlay()
        noteSelectedElement()
        if intrinsicContentSize != before { sizeChanged() }
    }

    private func sizeChanged() {
        invalidateIntrinsicContentSize()
        needsLayout = true
    }

    /// The locale the views show: the control's, with the clock the person's setting forces.
    private var resolvedLocale: Locale {
        let source = locale ?? resolvedCalendar.locale ?? .current
        guard let forcedClock else { return source }
        if let shown = shownLocale, shown.source == source, shown.clock == forcedClock { return shown.locale }
        let forced = source.following(forcedClock: forcedClock)
        shownLocale = (source, forcedClock, forced)
        return forced
    }

    /// The last locale made for a forced clock, so that a change of the date makes none.
    private var shownLocale: (source: Locale, clock: DateFieldFormat.HourCycle, locale: Locale)?

    /// The clock the person's system setting forces on every locale, as natively
    /// ([#32](https://github.com/martonpaulo/MacDatePicker/issues/32)). A test gives its own.
    ///
    /// shortcut: read once for each control, to be observed when a control must follow a change
    /// of the setting while it is alive.
    var forcedClock = DateFieldFormat.HourCycle.forced(by: .standard) {
        didSet { if forcedClock != oldValue { applyModel() } }
    }

    private func applyGraphicalModel() {
        let elements = datePickerElements
        let showsTime = !elements.isDisjoint(with: .hourMinuteSecond)
        var model = graphical.model
        model.date = dateValue
        model.timeInterval = selection.timeInterval
        model.minuteInterval = interval
        // With no element at all the control still shows the days, so it is never empty.
        model.showsDate = !elements.isDisjoint(with: .yearMonthDay) || !showsTime
        model.showsTime = showsTime
        model.showsSeconds = elements.contains(.hourMinuteSecond)
        model.selectsRange = datePickerMode == .range && extras.kind == .native
        model.extras = extras
        model.allowed = allowed
        model.today = now()
        model.calendar = resolvedCalendar
        model.locale = resolvedLocale
        graphical.model = model
    }

    private func applyFieldModel() {
        guard extras.kind != .duration else {
            let rule = durationRule(of: seconds)
            if (field.source as? DurationFieldSource)?.rule != rule { field.source = DurationFieldSource(rule) }
            return
        }
        // The era flag adds no segment, as natively: a calendar that needs its era shows it
        // whatever the flag says. With no element at all the field still shows the date.
        let dateAndTime: NSDatePicker.ElementFlags = [.yearMonthDay, .hourMinuteSecond]
        let shown = datePickerElements.intersection(dateAndTime)
        let elements = shown.isEmpty ? NSDatePicker.ElementFlags.yearMonthDay : shown
        let canBeEmpty = extras.kind == .optionalDate
        let isEmpty = canBeEmpty && extras.isEmpty
        let model = DateFieldView.Model(
            date: isEmpty ? emptyFieldDate : dateValue,
            elements: DatePickerElements(rawValue: elements.rawValue), allowed: allowed,
            calendar: resolvedCalendar, locale: resolvedLocale, minuteInterval: interval,
            format: fieldFormat?.rules ?? .native, isEmpty: isEmpty, canBeEmpty: canBeEmpty)
        // A source is made only for a new model: making one lays the segments out again, and a
        // new source ends the typing.
        if (field.source as? DateFieldSource)?.model != model { field.source = DateFieldSource(model: model) }
    }

    private func applyAppearance() {
        madeGraphical?.isHidden = !isGraphical
        field.isHidden = isGraphical
        stepper.isHidden = !showsStepper
        madeGraphical?.isBezeled = isBezeled
        field.look = DateFieldView.Look(
            isBezeled: isBezeled, isBordered: isBordered, drawsBackground: drawsBackground,
            backgroundColor: backgroundColor, textColor: textColor)
        applyModel()
        sizeChanged()
        needsDisplay = true
    }

    // MARK: Calendar overlay

    /// Whether the person closed the overlay with Escape. It then stays closed while the same
    /// segment is stepped or typed into.
    private var isOverlayDismissed = false
}

// The calendar overlay, apart from the class body so it stays within the lint's length.
extension MacDatePickerControl {
    /// The overlay is shown in both text styles while the field has the focus on a day, month or
    /// year segment, and never for a time segment or the graphical style, as natively.
    private func updateOverlay() {
        let dateParts: [DateFieldPart] = [.day, .month, .year, .weekday]
        let wanted =
            presentsCalendarOverlay && isEnabled && !isGraphical && field.isFocused && !isOverlayDismissed
            && field.selectedPart.map(dateParts.contains) ?? false
        guard wanted else { return overlay.close() }
        // A field with no date marks no day and shows the month of the date it starts from.
        let shown = (field.source as? DateFieldSource)?.model
        overlay.present(
            date: shown.flatMap { $0.isEmpty ? $0.date : nil } ?? dateValue, isEmpty: field.source.isEmpty,
            allowed: allowed, today: now(), calendar: resolvedCalendar, locale: resolvedLocale, under: field)
    }

    /// Escape, in the field or in the overlay's month: the overlay closes, the value stays, and
    /// the keys are the field's again. `false` when no overlay is open, so the key goes on.
    private func dismissOverlay() -> Bool {
        guard overlay.monthView != nil else { return false }
        isOverlayDismissed = true
        updateOverlay()
        window?.makeKey()
        return true
    }

    /// The app is no longer active: the overlay closes, as the native one does, and stays closed
    /// while the same segment is stepped or typed into (#51).
    @objc private func applicationResignedActive(_ notification: Notification) {
        guard overlay.monthView != nil else { return }
        isOverlayDismissed = true
        updateOverlay()
    }

    /// A click outside the overlay and the control: the overlay closes and the value stays. It
    /// stays closed until the person selects a segment again, with a click or the keys (#84).
    private func closeOverlayForOutsideClick() {
        isOverlayDismissed = true
        updateOverlay()
    }

    /// Tab in the overlay: the focus goes back to the field's window and moves on from the field.
    private func leaveOverlay(forward: Bool) {
        guard let window else { return }
        window.makeKey()
        if forward { window.selectKeyView(following: field) } else { window.selectKeyView(preceding: field) }
    }
}

// The empty field's date, apart from the class body so it stays within the lint's length.
extension MacDatePickerControl {
    /// The date a field with no date starts from: today, inside the limits. The date the empty
    /// field has is kept while it is still that day and allowed, so a change that does not touch
    /// the date leaves the model as it is and keeps a typed digit that waits (#62).
    private var emptyFieldDate: Date {
        let today = SelectionRules.clamp(now(), to: allowed)
        guard let current = (field.source as? DateFieldSource)?.model else { return today }
        let kept = current.date
        let keeps = current.isEmpty && resolvedCalendar.isDate(kept, inSameDayAs: today)
        return keeps && (allowed?.contains(kept) ?? true) ? kept : today
    }
}

// The visible month's notice, apart from the class body so it stays within the lint's length.
extension MacDatePickerControl {
    private func displayedMonthChanged() {
        guard !isShowingMonthByCode else { return }
        visibleDateComponentsDidChange?(visibleDateComponents)
    }
}
