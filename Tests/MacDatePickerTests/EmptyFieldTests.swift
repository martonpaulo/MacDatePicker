import AppKit
import Testing

@testable import MacDatePicker

/// The text styles with a date that can be absent: the `optionalDate` kind, an opt-in. Without it
/// the field always holds a date, as natively.
@Suite struct EmptyFieldTests {
    private typealias Harness = FieldHarness

    /// Today for these tests: 3 March 2027, 09:15:00 UTC.
    private static let today = Harness.date(2027, 3, 3, 9, 15, 0)

    /// A field of a date alone, in the `optionalDate` kind, at 17 December 2026.
    private static func harness(
        _ elements: NSDatePicker.ElementFlags = .yearMonthDay, style: NSDatePicker.Style = .textField
    ) -> Harness {
        let harness = Harness(elements)
        harness.control.now = { today }
        harness.control.datePickerStyle = style
        harness.control.selectionKind = .optionalDate
        harness.control.sizeToFit()
        harness.control.layoutSubtreeIfNeeded()
        harness.reset()
        return harness
    }

    // MARK: Off by default

    @Test func withoutTheKindTheFieldAlwaysHoldsADate() {
        let harness = Harness(.yearMonthDay)

        #expect(!harness.field.source.canBeEmpty && !harness.field.source.isEmpty)
        harness.control.selectedDate = nil
        #expect(harness.text == "12/17/2026")
        #expect(harness.press(.forwardDelete))
        harness.field.select(.day)
        harness.press(.delete, .delete, .delete, .delete)
        harness.field.clear()
        #expect(!harness.field.accessibilityPerformDelete())
        harness.press(.tab)

        #expect(harness.text == "12/17/2026")
        #expect(harness.control.selectedDate == Harness.date(2026, 12, 17))
        #expect(harness.receiver.actions == 0)
    }

    // MARK: No date

    @Test func noDateShowsDashesForEachSegmentAndKeepsTheSize() {
        let harness = Self.harness([.yearMonthDay, .hourMinuteSecond])
        let size = harness.control.intrinsicContentSize
        let separators = harness.field.segments.segments.filter { $0.field == nil }.map(\.text)

        harness.control.selectedDate = nil

        #expect(harness.text(of: .month) == "--" && harness.text(of: .day) == "--")
        #expect(harness.text(of: .year) == "----")
        #expect(harness.text(of: .hour) == "--" && harness.text(of: .dayPeriod) == "--")
        #expect(harness.field.segments.segments.filter { $0.field == nil }.map(\.text) == separators)
        #expect(harness.control.intrinsicContentSize == size)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17))
        #expect(harness.receiver.actions == 0)
    }

    @Test func aYearBesideAnEraHasTwoDashes() {
        let harness = Harness(.yearMonthDay, locale: "ja_JP", calendar: .japanese)
        harness.control.selectionKind = .optionalDate
        harness.control.selectedDate = nil

        #expect(harness.text(of: .year) == "--")
        #expect(!harness.text.contains { $0.isLetter && $0.isASCII })
    }

    @Test func forwardDeleteClearsTheDateAtOnce() {
        let harness = Self.harness()

        #expect(harness.press(.forwardDelete))

        #expect(harness.control.selectedDate == nil)
        #expect(harness.text == "--/--/----")
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17))
        #expect(harness.receiver.actions == 1)

        // Nothing is left to clear, and nothing is sent.
        harness.press(.forwardDelete, .delete)
        #expect(harness.receiver.actions == 1)
    }

    @Test func deleteRemovesTheDigitsOfTheSegmentAndThenClearsTheDate() {
        let harness = Self.harness()
        harness.field.select(.day)

        harness.press(.delete)
        #expect(harness.text == "12/1/2026")
        harness.press(.delete)
        #expect(harness.control.selectedDate != nil)
        #expect(harness.receiver.actions == 0)

        harness.press(.delete)
        #expect(harness.control.selectedDate == nil)
        #expect(harness.text == "--/--/----")
        #expect(harness.receiver.actions == 1)
    }

    @Test func deleteInASegmentThatIsNotDigitsClearsTheDate() {
        let harness = Self.harness([.yearMonthDay, .hourMinute])
        harness.field.select(.dayPeriod)

        harness.press(.delete)

        #expect(harness.control.selectedDate == nil)
        #expect(harness.receiver.actions == 1)
    }

    // MARK: Calendar overlay

    @Test func theOverlayMarksNoDayWithoutADateAndADayPickedThereSetsIt() throws {
        let harness = Self.harness([.yearMonthDay, .hourMinuteSecond])
        let window = Offscreen.window(holding: harness.control)
        harness.control.presentsCalendarOverlay = true
        harness.control.selectedDate = nil
        #expect(window.makeFirstResponder(harness.field))

        let month = try #require(harness.control.overlay.monthView)
        #expect(month.model.selection == nil)
        #expect(month.grid.days.allSatisfy { $0.rangePosition == nil })
        #expect(month.model.displayedMonth == Self.today)
        try Snapshot.write(month, named: "overlay-no-date")
        try Snapshot.write(month, named: "overlay-no-date-dark", dark: true)

        // 10 March 2027, in the month of today, at the time the empty field starts from.
        let index = try #require(month.grid.days.firstIndex { $0.label == "10" && $0.isInDisplayedMonth })
        month.press(dayAt: index)

        #expect(harness.control.selectedDate == Harness.date(2027, 3, 10, 9, 15, 0))
        #expect(harness.receiver.actions == 1)
        #expect(month.model.selection?.lowerBound == Harness.date(2027, 3, 10, 9, 15, 0))
    }

    @Test func theOverlayOfAnEmptyFieldKeepsTheMonthThePersonMovedTo() throws {
        let harness = Self.harness()
        let window = Offscreen.window(holding: harness.control)
        harness.control.presentsCalendarOverlay = true
        harness.control.selectedDate = nil
        #expect(window.makeFirstResponder(harness.field))
        let month = try #require(harness.control.overlay.monthView)

        month.navigate(.next)
        harness.field.select(.year)

        #expect(month.model.displayedMonth != Self.today)
        // A date cleared while the overlay is open leaves no day marked.
        harness.control.selectedDate = Harness.date(2026, 12, 17)
        #expect(month.model.selection?.lowerBound == Harness.date(2026, 12, 17))
        harness.control.selectedDate = nil
        #expect(month.model.selection == nil && month.model.displayedMonth == Self.today)
    }

    // MARK: From no date to a date

    @Test(arguments: [DateFieldStep.up, .down])
    func theFirstStepGivesToday(step: DateFieldStep) {
        let harness = Self.harness()
        harness.control.selectedDate = nil

        harness.field.select(.year)
        harness.field.step(step)
        #expect(harness.control.selectedDate == Self.today)
        #expect(harness.text == "03/03/2027")
        #expect(harness.receiver.actions == 1)

        // The next step is a step of the selected segment.
        harness.field.step(.up)
        #expect(harness.text == "03/03/2028")
    }

    @Test func theStepperFillsTheFieldToo() {
        let harness = Self.harness(style: .textFieldAndStepper)
        harness.control.selectedDate = nil

        harness.control.stepper.onStep?(.up)

        #expect(harness.control.selectedDate == Self.today)
    }

    @Test func aTypedValueReplacesItsSegmentOfToday() {
        let harness = Self.harness()
        harness.control.selectedDate = nil

        harness.type("1", into: .day)
        // The digit waits: the day shows it and the other segments stay dashes.
        #expect(harness.text == "--/1/----")
        #expect(harness.control.selectedDate == nil)

        harness.type("9")
        #expect(harness.control.selectedDate == Harness.date(2027, 3, 19, 9, 15, 0))
        #expect(harness.text == "03/19/2027")
        #expect(harness.receiver.actions == 1)
    }

    /// The present moves on while a digit waits. A change that does not touch the date keeps the
    /// digit, and the value it makes keeps the rest of the date it started from (#62).
    @Test func aWaitingDigitSurvivesAChangeThatDoesNotTouchTheDate() {
        final class MovingClock {
            var date = EmptyFieldTests.today
        }
        let clock = MovingClock()
        let harness = Self.harness()
        harness.control.now = { clock.date }
        harness.control.selectedDate = nil

        harness.type("1", into: .day)
        clock.date = Harness.date(2027, 3, 3, 9, 16, 0)
        harness.control.drawsBackground = true

        #expect(harness.field.entry != nil)
        #expect(harness.text == "--/1/----")
        harness.type("9")
        #expect(harness.control.selectedDate == Harness.date(2027, 3, 19, 9, 15, 0))
        #expect(harness.receiver.actions == 1)
    }

    @Test func digitsThatAreNoValueLeaveTheFieldWithNoDate() {
        let harness = Self.harness()
        harness.control.selectedDate = nil

        harness.type("0", into: .month)
        harness.press(.tab)
        harness.type("1", into: .day)
        harness.press(.delete, .delete, .delete)
        harness.press(.tab)

        #expect(harness.control.selectedDate == nil)
        #expect(harness.text == "--/--/----")
        #expect(harness.receiver.actions == 0)
    }

    @Test func todayOutsideTheLimitsStartsAtTheNearestAllowedDate() {
        let harness = Self.harness()
        harness.control.selectedDate = nil
        harness.control.minDate = Harness.date(2027, 6, 1)

        harness.field.step(.up)

        #expect(harness.control.selectedDate == Harness.date(2027, 6, 1))
    }

    @Test func theMonthAndTheFieldAgree() {
        let harness = Self.harness()
        harness.press(.forwardDelete)

        harness.control.datePickerStyle = .clockAndCalendar
        #expect(!harness.control.graphical.monthView.grid.days.contains { $0.rangePosition != nil })

        harness.control.selectedDate = Harness.date(2026, 12, 9)
        harness.control.datePickerStyle = .textField
        #expect(harness.text == "12/09/2026")
    }

    // MARK: Assistive technology

    @Test func assistiveTechnologyReadsNoDateAndClearsADate() {
        let harness = Self.harness()
        let delete = #selector(NSView.accessibilityPerformDelete)

        #expect(harness.field.accessibilityValue() as? Date == Harness.date(2026, 12, 17))
        #expect(harness.field.isAccessibilitySelectorAllowed(delete))
        #expect(harness.field.accessibilityPerformDelete())

        #expect(harness.control.selectedDate == nil)
        #expect(harness.field.accessibilityValue() == nil)
        // The dashes are no value: an empty date has no value description (#59).
        #expect(harness.field.accessibilityValueDescription() == nil)
        let segments = harness.field.accessibilityChildren() as? [NSAccessibilityElement] ?? []
        #expect(segments.map { $0.accessibilityValue() as? String } == ["--", "--", "----"])
        #expect(!harness.field.isAccessibilitySelectorAllowed(delete))
        #expect(!harness.field.accessibilityPerformDelete())
        #expect(harness.receiver.actions == 1)
    }

    // MARK: Pictures

    @Test(arguments: [false, true])
    func theEmptyFieldIsDrawn(dark: Bool) throws {
        let suffix = dark ? "-dark" : ""
        for (name, style) in [
            ("field-empty", NSDatePicker.Style.textField), ("field-empty-stepper", .textFieldAndStepper),
        ] {
            let harness = Self.harness([.yearMonthDay, .hourMinute], style: style)
            harness.control.selectedDate = nil
            harness.field.marksSelectionWithoutKeyWindow = true
            _ = Offscreen.window(holding: harness.control).makeFirstResponder(harness.field)
            try Snapshot.write(harness.control, named: "\(name)\(suffix)", dark: dark)
        }
    }
}
