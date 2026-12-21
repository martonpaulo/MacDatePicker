import AppKit
import MacDatePickerKit
import Testing

@testable import MacDatePicker

/// What assistive technology reaches when it walks from the window down, as VoiceOver does
/// (https://github.com/martonpaulo/MacDatePicker/issues/24).
///
/// The native control answers as one date and time area, whose value is the date, with its
/// stepper or its three month buttons under it. MacDatePicker answers as the same area and
/// puts every day, every segment and the stepper under it.
@Suite struct AccessibilityTreeTests {
    private typealias Harness = FieldHarness

    /// One element as the walk meets it.
    private struct Found {
        let element: NSAccessibilityProtocol
        let depth: Int

        var role: NSAccessibility.Role? { element.accessibilityRole() }
        var label: String { element.accessibilityLabel() ?? "" }
    }

    /// Every element under a view, in the order of the walk, the view itself left out.
    private static func walk(from root: NSAccessibilityProtocol, depth: Int = 0) -> [Found] {
        let children = (root.accessibilityChildren() ?? []).compactMap { $0 as? NSAccessibilityProtocol }
        return children.flatMap { [Found(element: $0, depth: depth)] + walk(from: $0, depth: depth + 1) }
    }

    private static func content(holding view: NSView) throws -> NSView {
        view.frame.size = view.fittingSize
        return try #require(Offscreen.window(holding: view).contentView)
    }

    private static func control(
        _ style: NSDatePicker.Style, _ elements: NSDatePicker.ElementFlags = [.yearMonthDay, .hourMinute]
    ) -> MacDatePickerControl {
        let harness = Harness(elements)
        harness.control.datePickerStyle = style
        harness.control.sizeToFit()
        harness.control.layoutSubtreeIfNeeded()
        return harness.control
    }

    private static func native(
        _ style: NSDatePicker.Style, _ elements: NSDatePicker.ElementFlags = [.yearMonthDay, .hourMinute]
    ) -> NSDatePicker {
        let picker = NSDatePicker()
        picker.datePickerStyle = style
        picker.datePickerElements = elements
        picker.dateValue = Harness.date(2026, 12, 17)
        picker.sizeToFit()
        return picker
    }

    @Test(arguments: [NSDatePicker.Style.textField, .textFieldAndStepper, .clockAndCalendar])
    func theControlIsOneDateAndTimeAreaWithTheDateAsTheNativeOne(style: NSDatePicker.Style) throws {
        let ours = try #require(Self.walk(from: try Self.content(holding: Self.control(style))).first)
        let native = try #require(Self.walk(from: try Self.content(holding: Self.native(style))).first)

        #expect(native.role?.rawValue == "AXDateTimeArea" && native.element.isAccessibilityElement())
        #expect(ours.role == native.role)
        #expect(ours.element.isAccessibilityElement())
        #expect(ours.element.accessibilityValue() as? Date == Harness.date(2026, 12, 17))
        #expect(native.element.accessibilityValue() as? Date == Harness.date(2026, 12, 17))
        #expect(ours.element.isAccessibilityEnabled() == native.element.isAccessibilityEnabled())
        #expect(ours.element.accessibilityRoleDescription() == native.element.accessibilityRoleDescription())
    }

    /// What assistive technology is told of the selected segment, against the native field, in
    /// place of a pass with a screen reader (#45). The native field is one area whose value is
    /// the date and which names no selected segment. Ours tells the same of its area, and adds
    /// the selected segment as one element with a name, a text and a step of its own. The native
    /// area refuses its increment in a window that is not shown, so the step is ours alone.
    @Test func theSelectedSegmentIsToldAsTheNativeFieldTellsItAndByItsOwnElement() throws {
        let control = Self.control(.textFieldAndStepper)
        let picker = Self.native(.textFieldAndStepper)
        let ours = try #require(Self.walk(from: try Self.content(holding: control)).first)
        let nativeContent = try Self.content(holding: picker)
        let native = try #require(Self.walk(from: nativeContent).first)
        // The native field selects its first segment, the month, when it takes the focus.
        #expect(nativeContent.window?.makeFirstResponder(picker) == true)
        control.field.select(.month)

        #expect(ours.role == native.role)
        #expect(ours.element.accessibilityRoleDescription() == native.element.accessibilityRoleDescription())
        #expect(ours.element.accessibilityValue() as? Date == Harness.date(2026, 12, 17))
        #expect(native.element.accessibilityValue() as? Date == Harness.date(2026, 12, 17))
        #expect(ours.element.isAccessibilityEnabled() == native.element.isAccessibilityEnabled())
        #expect((native.element.accessibilitySelectedChildren() ?? []).isEmpty)

        let selected = try #require(control.field.accessibilitySelectedChildren() as? [NSAccessibilityElement])
        #expect(selected.count == 1)
        #expect(selected.first?.accessibilityRole() == .incrementor)
        #expect(selected.first?.accessibilityLabel() == "month")
        #expect(selected.first?.accessibilityValue() as? String == "12")
        #expect(selected.first?.accessibilityPerformIncrement() == true)
        #expect(control.dateValue == Harness.date(2027, 1, 17))
        #expect(ours.element.accessibilityValue() as? Date == Harness.date(2027, 1, 17))
    }

    @Test func theWalkReachesEverySegmentAndTheStepperOfATextStyle() throws {
        let found = Self.walk(from: try Self.content(holding: Self.control(.textFieldAndStepper)))
        let segments = found.filter { $0.role == .incrementor && $0.depth == 2 }

        #expect(segments.map(\.label) == ["month", "day", "year", "hour", "minute", "AM/PM"])
        #expect(
            segments.compactMap { $0.element.accessibilityValue() as? String } == ["12", "17", "2026", "3", "30", "PM"])
        // The field, then the stepper, as the native area holds its stepper.
        #expect(found.filter { $0.depth == 1 }.map(\.role) == [.group, .incrementor])

        let plain = Self.walk(from: try Self.content(holding: Self.control(.textField)))
        #expect(plain.filter { $0.depth == 1 }.map(\.role) == [.group])
        #expect(plain.filter { $0.role == .incrementor }.count == 6)
    }

    @Test func theWalkReachesEveryDayTheMonthButtonsAndTheClock() throws {
        let found = Self.walk(from: try Self.content(holding: Self.control(.clockAndCalendar)))
        let buttons = found.filter { $0.role == .button }

        // The month, then the clock, in the order they are drawn: the clock holds its hour, its
        // minute and its half of the day (#59).
        #expect(found.filter { $0.depth == 1 }.map(\.role) == [.group, .group])
        #expect(found.suffix(3).map(\.role) == [.incrementor, .incrementor, .button])
        #expect(buttons.count == 42 + 3 + 1)
        #expect(buttons.contains { $0.label.contains("December 17, 2026") })
        #expect(buttons.allSatisfy { !$0.label.isEmpty && !$0.element.accessibilityFrame().isEmpty })

        // The native area holds only the three buttons of its month on macOS 27; macOS 26 does not
        // report them (#191).
        if #available(macOS 27, *) {
            let native = Self.walk(from: try Self.content(holding: Self.native(.clockAndCalendar)))
            #expect(native.filter { $0.role == .button }.count == 3)
        }

        let dateOnly = Self.walk(from: try Self.content(holding: Self.control(.clockAndCalendar, .yearMonthDay)))
        #expect(dateOnly.filter { $0.depth == 1 }.map(\.role) == [.group])
        let timeOnly = Self.walk(from: try Self.content(holding: Self.control(.clockAndCalendar, .hourMinute)))
        #expect(timeOnly.filter { $0.depth == 1 }.map(\.role) == [.group])
    }

    /// With seconds shown, the clock holds a seconds element between the minute and the half of
    /// the day, as the field holds a seconds segment; without them it keeps three parts (#168).
    @Test func theClockHasASecondsElementOnlyWhenItShowsSeconds() throws {
        let clock = { (elements: NSDatePicker.ElementFlags) in
            let found = Self.walk(from: try Self.content(holding: Self.control(.clockAndCalendar, elements)))
            return found.suffix(4).map(\.role)
        }

        #expect(try clock([.yearMonthDay, .hourMinuteSecond]) == [.incrementor, .incrementor, .incrementor, .button])
        #expect(try clock([.yearMonthDay, .hourMinute]).suffix(3) == [.incrementor, .incrementor, .button])
        #expect(try clock([.yearMonthDay, .hourMinute]).first != .incrementor)
    }

    @Test func everyElementLeadsBackToTheWindow() throws {
        for style in [NSDatePicker.Style.textFieldAndStepper, .clockAndCalendar] {
            let content = try Self.content(holding: Self.control(style))
            for found in Self.walk(from: content) {
                var element: NSAccessibilityProtocol? = found.element
                var steps = 0
                while let current = element, !(current is NSWindow), steps < 10 {
                    element = current.accessibilityParent() as? NSAccessibilityProtocol
                    steps += 1
                }
                #expect(element is NSWindow, "\(found.role?.rawValue ?? "") \(found.label)")
            }
        }
    }

    /// Every control a pointer acts on in the graphical style, as the control reports it from
    /// inside a window, has the size the Human Interface Guidelines recommend on macOS: the days,
    /// the month's three controls and the parts of the clock, its AM/PM word too
    /// ([#158](https://github.com/martonpaulo/MacDatePicker/issues/158)). The roles are those the
    /// measurement of the hit targets counts. With the month and year jump on, the two pop-up
    /// buttons of the title are among them
    /// ([#159](https://github.com/martonpaulo/MacDatePicker/issues/159)).
    @Test(arguments: [false, true])
    func everyPointerTargetOfTheGraphicalStyleHasTheRecommendedSize(jump: Bool) throws {
        let roles: Set<NSAccessibility.Role> = [.button, .incrementor, .popUpButton, .checkBox, .radioButton]
        let control = Self.control(.clockAndCalendar)
        control.allowsMonthYearJump = jump
        let found = Self.walk(from: try Self.content(holding: control))
        let targets = found.filter { $0.role.map(roles.contains) ?? false }

        // The three controls of the month, its days, then the hour, the minute and the word.
        let withoutJump = MonthNavigationControl.allCases.count + MonthGrid.dayCount + 3
        #expect(targets.count == withoutJump + (jump ? 2 : 0))
        for target in targets {
            let size = target.element.accessibilityFrame().size
            #expect(size.width >= 28 && size.height >= 28, "\(target.label) \(size)")
        }
    }

    /// A disabled picker reports each of its parts disabled, also when assistive technology read
    /// the parts before, and the parts report their own state again once it is enabled (#167).
    @Test(arguments: [NSDatePicker.Style.textField, .textFieldAndStepper, .clockAndCalendar])
    func everyPartOfADisabledPickerIsDisabled(style: NSDatePicker.Style) throws {
        let control = Self.control(style)
        control.allowsMonthYearJump = true
        // Days before the 10th and the previous month cannot be chosen, so some parts start disabled.
        control.minDate = Harness.date(2026, 12, 10)
        let content = try Self.content(holding: control)
        let roles: Set<NSAccessibility.Role> = [.button, .incrementor, .popUpButton]
        let parts = { Self.walk(from: content).filter { $0.depth > 0 && $0.role.map(roles.contains) ?? false } }
        let enabled = parts().map { $0.element.isAccessibilityEnabled() }
        #expect(enabled.contains(true))
        if style == .clockAndCalendar { #expect(enabled.contains(false)) }

        control.isEnabled = false
        let disabled = parts()
        #expect(disabled.count == enabled.count)
        for part in disabled {
            #expect(!part.element.isAccessibilityEnabled(), "\(part.role?.rawValue ?? "") \(part.label)")
        }

        control.isEnabled = true
        #expect(parts().map { $0.element.isAccessibilityEnabled() } == enabled)
    }

    @Test func theMonthOfTheCalendarOverlayIsReachedFromTheViewThatHoldsIt() throws {
        let harness = Harness(.yearMonthDay)
        harness.control.datePickerStyle = .textField
        harness.control.presentsCalendarOverlay = true
        _ = Keys.inWindow(harness)
        let month = try #require(harness.control.overlay.monthView)
        // The popover holds the month in a plain view, as this one.
        let holder = NSView(frame: month.frame)
        holder.addSubview(month)

        let found = Self.walk(from: holder)
        #expect(found.first?.role == .group && found.first?.label == "December 2026")
        #expect(found.filter { $0.role == .button }.count == 42 + 3)
    }
}
