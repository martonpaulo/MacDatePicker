import AppKit
import Testing

@testable import MacDatePicker

@Suite struct MacDatePickerControlTests {
    private typealias Receiver = ActionReceiver

    private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        calendar.locale = Locale(identifier: "en_US")
        return calendar
    }

    private static func date(_ day: Int, hour: Int = 10) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour)) ?? .distantPast
    }

    private static func control() -> MacDatePickerControl {
        let control = MacDatePickerControl(frame: .zero)
        control.datePickerStyle = .clockAndCalendar
        control.calendar = calendar
        control.dateValue = date(17)
        return control
    }

    @Test func theDefaultsAreTheNativeDefaults() {
        let ours = MacDatePickerControl(frame: .zero)
        let native = NSDatePicker(frame: .zero)

        #expect(ours.datePickerStyle == native.datePickerStyle)
        #expect(ours.datePickerMode == native.datePickerMode)
        #expect(ours.datePickerElements == native.datePickerElements)
        #expect(ours.isBezeled == native.isBezeled)
        #expect(ours.isBordered == native.isBordered)
        #expect(ours.drawsBackground == native.drawsBackground)
        #expect(ours.presentsCalendarOverlay == native.presentsCalendarOverlay)
        #expect(ours.minDate == native.minDate && ours.maxDate == native.maxDate)
        #expect(ours.timeInterval == native.timeInterval)
    }

    @Test func aDateSetInCodeIsClampedAndSendsNoAction() {
        let control = Self.control()
        let receiver = Receiver()
        control.target = receiver
        control.action = #selector(Receiver.changed(_:))
        control.maxDate = Self.date(20)

        control.dateValue = Self.date(25)

        #expect(control.dateValue == Self.date(20))
        #expect(receiver.actions == 0)
    }

    @Test func aLimitSetAfterTheDateMovesTheDateInside() {
        let control = Self.control()
        control.minDate = Self.date(19)
        #expect(control.dateValue == Self.date(19))
    }

    @Test func theIntervalIsZeroOutsideRangeMode() {
        let control = Self.control()
        control.timeInterval = 86_400
        #expect(control.timeInterval == 0)

        control.datePickerMode = .range
        control.timeInterval = 86_400
        #expect(control.timeInterval == 86_400)

        control.datePickerMode = .single
        #expect(control.timeInterval == 0)
    }

    @Test func aChangeByThePersonAsksTheDelegateThenSendsTheAction() throws {
        // A control sends its action through the application object, which a test must create.
        _ = NSApplication.shared
        let control = Self.control()
        let receiver = Receiver()
        receiver.replacement = Self.date(3)
        control.maxDate = Self.date(20)
        control.delegate = receiver
        control.target = receiver
        control.action = #selector(Receiver.changed(_:))
        let graphical = try #require(control.subviews.first as? GraphicalPickerView)

        graphical.onChange?(Self.date(25), 0)

        #expect(receiver.proposals == [Self.date(20)])
        #expect(control.dateValue == Self.date(3))
        #expect(receiver.actions == 1)
    }

    @Test func aValueSetInCodeAsksTheDelegateAndSendsNoAction() {
        let control = Self.control()
        let receiver = Receiver()
        receiver.replacement = Self.date(3)
        control.delegate = receiver
        control.target = receiver
        control.action = #selector(Receiver.changed(_:))

        control.dateValue = Self.date(9)

        #expect(receiver.proposals == [Self.date(9)])
        #expect(control.dateValue == Self.date(3))
        #expect(receiver.actions == 0)
    }

    @Test func aChangeByThePersonThatChangesNothingSendsNoAction() throws {
        _ = NSApplication.shared
        let control = Self.control()
        let receiver = Receiver()
        control.target = receiver
        control.action = #selector(Receiver.changed(_:))
        let graphical = try #require(control.subviews.first as? GraphicalPickerView)

        graphical.onChange?(control.dateValue, 0)

        #expect(receiver.actions == 0)
    }

    @Test func focusGivenToTheControlGoesToThePartThatTakesKeys() {
        let control = Self.control()
        // The window is never shown: it only gives the control a responder chain.
        let window = NSWindow(contentRect: .zero, styleMask: [], backing: .buffered, defer: true)
        window.contentView?.addSubview(control)

        control.datePickerStyle = .textFieldAndStepper
        #expect(window.makeFirstResponder(control))
        #expect(window.firstResponder === control.field)

        control.datePickerStyle = .clockAndCalendar
        control.datePickerElements = .hourMinute
        #expect(window.makeFirstResponder(control))
        #expect(window.firstResponder is ClockView)

        control.datePickerElements = .yearMonthDay
        #expect(window.makeFirstResponder(control))
        #expect(window.firstResponder is MonthView)
    }

    @Test func theElementsChooseThePartsAndTheSize() {
        let control = Self.control()

        control.datePickerElements = .yearMonthDay
        let monthOnly = control.intrinsicContentSize
        control.datePickerElements = .hourMinute
        let clockOnly = control.intrinsicContentSize
        control.datePickerElements = [.yearMonthDay, .hourMinuteSecond]
        let both = control.intrinsicContentSize

        #expect(monthOnly.width < both.width && clockOnly.height < both.height)
        #expect(monthOnly != clockOnly)
    }

    @Test func theTimeZoneAndLocaleReachTheParts() throws {
        let control = Self.control()
        let tokyo = try #require(TimeZone(identifier: "Asia/Tokyo"))
        control.timeZone = tokyo
        control.forcedClock = nil
        control.locale = Locale(identifier: "pt_BR")
        let graphical = try #require(control.subviews.first as? GraphicalPickerView)

        #expect(graphical.model.calendar.timeZone == tokyo)
        #expect(graphical.model.locale.identifier == "pt_BR")
    }

    @Test func aDisabledControlDisablesItsParts() throws {
        let control = Self.control()
        control.isEnabled = false
        let graphical = try #require(control.subviews.first as? GraphicalPickerView)
        #expect(!graphical.isEnabled)
    }

    /// What `NSControl` archives reaches the parts the control draws with.
    @Test func anArchivedControlKeepsItsEnabledStateAndItsFocusRing() throws {
        let original = MacDatePickerControl(frame: NSRect(x: 0, y: 0, width: 180, height: 26))
        original.isEnabled = false
        original.focusRingType = .none
        let data = try NSKeyedArchiver.archivedData(withRootObject: original, requiringSecureCoding: false)
        let unarchiver = try NSKeyedUnarchiver(forReadingFrom: data)
        unarchiver.requiresSecureCoding = false
        let loaded = try #require(
            unarchiver.decodeObject(forKey: NSKeyedArchiveRootObjectKey) as? MacDatePickerControl)

        #expect(!loaded.isEnabled && !loaded.field.isEnabled && !loaded.stepper.isEnabled)
        #expect(loaded.focusRingType == .none && loaded.field.focusRingType == .none)
    }
}
