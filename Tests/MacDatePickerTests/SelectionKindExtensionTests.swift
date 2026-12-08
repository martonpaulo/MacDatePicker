import AppKit
import MacDatePickerKit
import Testing

@testable import MacDatePicker

/// The selection kinds of `UICalendarView`, with the values observed in
/// docs/research/2026-12-ios-controls-behaviour.md.
@Suite struct SelectionKindExtensionTests {
    private typealias Harness = FieldHarness

    /// December 2026 in the graphical style, with 17 December as the date.
    private static func harness(_ kind: MacDatePickerSelectionKind, firstWeekday: Int = 1) -> Harness {
        let harness = Harness(.yearMonthDay)
        var calendar = harness.calendar
        calendar.firstWeekday = firstWeekday
        harness.control.calendar = calendar
        harness.control.datePickerStyle = .clockAndCalendar
        harness.control.selectionKind = kind
        harness.control.layoutSubtreeIfNeeded()
        harness.reset()
        return harness
    }

    private static func index(ofDay day: Int, in month: MonthView) -> Int {
        month.grid.days.firstIndex { $0.isInDisplayedMonth && $0.label == String(day) } ?? 0
    }

    private static func press(_ day: Int, _ pick: DaySelection.Days.Pick = .only, in harness: Harness) {
        let month = harness.control.graphical.monthView
        month.press(dayAt: index(ofDay: day, in: month), pick)
    }

    private static func selectedLabels(_ harness: Harness) -> [String] {
        harness.control.graphical.monthView.grid.days.filter { $0.rangePosition != nil }.map(\.label)
    }

    private static func day(_ day: Int, month: Int = 12) -> DateComponents {
        DateComponents(era: 1, year: 2026, month: month, day: day)
    }

    // MARK: Several days

    @Test func aCommandClickAddsADayAndASecondOneRemovesIt() {
        let harness = Self.harness(.multipleDates)

        Self.press(8, .toggle, in: harness)
        Self.press(21, .toggle, in: harness)
        #expect(harness.control.selectedDates == [Self.day(8), Self.day(21)])
        #expect(Self.selectedLabels(harness) == ["8", "21"])
        #expect(harness.control.dateValue == Harness.date(2026, 12, 21))

        Self.press(21, .toggle, in: harness)
        #expect(harness.control.selectedDates == [Self.day(8)])
        #expect(harness.receiver.actions == 3)
        #expect(harness.control.timeInterval == 0)
    }

    /// https://github.com/martonpaulo/MacDatePicker/issues/19
    @Test func daysReadFromTheCalendarAreAllMarkedAndReadBackInOneForm() {
        let harness = Self.harness(.multipleDates)
        let read = [8, 9, 24].map {
            harness.calendar.dateComponents([.era, .year, .month, .day], from: Harness.date(2026, 12, $0))
        }
        // An app's own way to write a day: no era, and parts that name no day.
        let written = DateComponents(year: 2026, month: 12, day: 3, hour: 14)

        harness.control.selectedDates = Set(read + [written])

        #expect(Self.selectedLabels(harness) == ["3", "8", "9", "24"])
        #expect(harness.control.selectedDates == [Self.day(3), Self.day(8), Self.day(9), Self.day(24)])
    }

    @Test func aPlainClickSelectsOnlyThatDay() {
        let harness = Self.harness(.multipleDates)
        harness.control.selectedDates = [Self.day(3), Self.day(8), Self.day(24)]

        Self.press(10, in: harness)
        #expect(harness.control.selectedDates == [Self.day(10)])
        #expect(harness.receiver.actions == 1)

        // The only selected day stays selected, and nothing is sent.
        Self.press(10, in: harness)
        #expect(harness.control.selectedDates == [Self.day(10)])
        #expect(harness.receiver.actions == 1)
    }

    @Test func aShiftClickAddsTheDaysFromTheLastPickedDayAndLeavesOutARefusedDay() {
        let harness = Self.harness(.multipleDates)
        harness.control.canSelectDate = { $0 != Harness.date(2026, 12, 10, 0, 0, 0) }

        // No day is picked yet, so Shift picks the one day.
        Self.press(3, .extend, in: harness)
        #expect(harness.control.selectedDates == [Self.day(3)])

        Self.press(8, .toggle, in: harness)
        Self.press(12, .extend, in: harness)
        #expect(Self.selectedLabels(harness) == ["3", "8", "9", "11", "12"])

        Self.press(6, .extend, in: harness)
        #expect(Self.selectedLabels(harness) == ["3", "6", "7", "8", "9", "11", "12"])
        #expect(harness.receiver.actions == 4)
    }

    @Test func theModifierKeysOfAClickChooseThePick() throws {
        let harness = Self.harness(.multipleDates)
        let month = harness.control.graphical.monthView
        let window = Offscreen.window(holding: harness.control)
        func click(_ day: Int, _ flags: NSEvent.ModifierFlags) throws {
            let rect = month.dayRect(at: Self.index(ofDay: day, in: month))
            let event = try #require(
                NSEvent.mouseEvent(
                    with: .leftMouseDown, location: month.convert(CGPoint(x: rect.midX, y: rect.midY), to: nil),
                    modifierFlags: flags, timestamp: 0, windowNumber: window.windowNumber, context: nil,
                    eventNumber: 0, clickCount: 1, pressure: 1))
            month.mouseDown(with: event)
        }

        try click(8, [])
        try click(10, .command)
        try click(12, .shift)
        #expect(Self.selectedLabels(harness) == ["8", "10", "11", "12"])
        try click(8, .command)
        #expect(Self.selectedLabels(harness) == ["10", "11", "12"])
        try click(21, [])
        #expect(Self.selectedLabels(harness) == ["21"])
    }

    @Test func spaceAndReturnToggleTheFocusedDayAndTheArrowsOnlyMoveTheFocus() {
        let harness = Self.harness(.multipleDates)
        let month = harness.control.graphical.monthView

        month.insertText(" ")
        #expect(harness.control.selectedDates == [Self.day(17)])
        month.moveRight(nil)
        #expect(harness.control.selectedDates == [Self.day(17)])
        #expect(month.focusedIndex == Self.index(ofDay: 18, in: month))
        month.insertNewline(nil)
        #expect(harness.control.selectedDates == [Self.day(17), Self.day(18)])
        month.insertNewline(nil)
        #expect(harness.control.selectedDates == [Self.day(17)])
    }

    @Test func daysSetInCodeAreDrawnAndSendNoAction() {
        let harness = Self.harness(.multipleDates)

        harness.control.selectedDates = [Self.day(3), Self.day(30), Self.day(2, month: 11)]

        #expect(Self.selectedLabels(harness) == ["3", "30"])
        #expect(harness.control.graphical.monthView.grid.days.filter { $0.rangePosition != nil }.count == 2)
        #expect(harness.receiver.actions == 0)
    }

    @Test func aLimitRemovesTheSelectedDaysOutsideIt() {
        let harness = Self.harness(.multipleDates)
        harness.control.selectedDates = [Self.day(3), Self.day(10), Self.day(30)]

        harness.control.minDate = Harness.date(2026, 12, 10)
        #expect(harness.control.selectedDates == [Self.day(10), Self.day(30)])

        harness.control.selectedDates = [Self.day(1), Self.day(11)]
        #expect(harness.control.selectedDates == [Self.day(11)])
    }

    @Test func assistiveTechnologyReadsEachSelectedDayAndTogglesIt() throws {
        let harness = Self.harness(.multipleDates)
        harness.control.selectedDates = [Self.day(8)]
        // Today is another day, so the label has no word for today, whatever day the test runs.
        harness.control.graphical.model.today = Harness.date(2026, 12, 17)
        let month = harness.control.graphical.monthView
        let days = (month.accessibilityChildren() as? [NSAccessibilityElement] ?? []).dropFirst(3)
        let eighth = try #require(days.first { $0.isAccessibilitySelected() })

        #expect(eighth.accessibilityLabel() == "Tuesday, December 8, 2026")
        #expect(eighth.accessibilityPerformPress())
        #expect(harness.control.selectedDates.isEmpty)
    }

    // MARK: An optional date

    @Test(arguments: [false, true])
    func deleteClearsTheDateAndASecondPressDoesNot(forward: Bool) {
        let harness = Self.harness(.optionalDate)
        let month = harness.control.graphical.monthView

        Self.press(17, in: harness)
        #expect(harness.control.selectedDate == Harness.date(2026, 12, 17))
        #expect(harness.receiver.actions == 0)

        if forward { month.deleteForward(nil) } else { month.deleteBackward(nil) }
        #expect(harness.control.selectedDate == nil)
        #expect(Self.selectedLabels(harness).isEmpty)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17))
        #expect(harness.receiver.actions == 1)

        // With no date there is nothing to clear, and no action is sent.
        #expect(!month.clearOptionalDate())
        #expect(harness.receiver.actions == 1)

        Self.press(17, in: harness)
        #expect(harness.control.selectedDate == Harness.date(2026, 12, 17))
        #expect(harness.receiver.actions == 2)
    }

    @Test func assistiveTechnologyClearsTheDateFromTheSelectedDayOnly() throws {
        let harness = Self.harness(.optionalDate)
        let month = harness.control.graphical.monthView
        let days = Array((month.accessibilityChildren() as? [NSAccessibilityElement] ?? []).dropFirst(3))
        let selected = try #require(days.first { $0.isAccessibilitySelected() })
        let other = try #require(days.first { !$0.isAccessibilitySelected() })
        let delete = #selector(NSAccessibilityElement.accessibilityPerformDelete)

        #expect(!other.isAccessibilitySelectorAllowed(delete) && !other.accessibilityPerformDelete())
        #expect(selected.isAccessibilitySelectorAllowed(delete))
        #expect(selected.accessibilityPerformDelete())
        #expect(harness.control.selectedDate == nil)
        #expect(harness.receiver.actions == 1)
    }

    @Test func deleteIsNotTheMonthsKeyInTheOtherKinds() {
        for kind in [MacDatePickerSelectionKind.native, .multipleDates, .weekOfYear] {
            let harness = Self.harness(kind)
            harness.control.selectedDates = [Self.day(8)]
            #expect(!harness.control.graphical.monthView.clearOptionalDate())
            #expect(harness.control.selectedDates == [Self.day(8)])
        }
    }

    @Test func codeClearsTheDateAndSetsItAgain() {
        let harness = Self.harness(.optionalDate)

        harness.control.selectedDate = nil
        #expect(harness.control.selectedDate == nil)
        #expect(Self.selectedLabels(harness).isEmpty)

        harness.control.selectedDate = Harness.date(2026, 12, 9)
        #expect(Self.selectedLabels(harness) == ["9"])
        #expect(harness.receiver.actions == 0)
    }

    @Test func aLimitThatLeavesTheDateOutsideClearsIt() {
        let harness = Self.harness(.optionalDate)
        harness.control.minDate = Harness.date(2026, 12, 20)
        #expect(harness.control.selectedDate == nil)
    }

    @Test func anArrowKeySelectsADayWhenNoneIsSelected() {
        let harness = Self.harness(.optionalDate)
        harness.control.selectedDate = nil

        harness.control.graphical.monthView.moveRight(nil)

        #expect(harness.control.selectedDate != nil)
        #expect(harness.receiver.actions == 1)
    }

    // MARK: A week

    @Test(arguments: [(1, "13", "19"), (2, "14", "20"), (7, "12", "18")])
    func theWeekOfTheDateIsSevenDaysFromTheFirstWeekday(firstWeekday: Int, first: String, last: String) {
        let harness = Self.harness(.weekOfYear, firstWeekday: firstWeekday)
        let labels = Self.selectedLabels(harness)

        #expect(labels.count == 7)
        #expect(labels.first == first && labels.last == last)
    }

    @Test func aPressSelectsTheWeekOfThatDayAndNothingInsideTheSelectedWeek() {
        let harness = Self.harness(.weekOfYear)

        Self.press(15, in: harness)
        #expect(harness.receiver.actions == 0)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17))

        // The week of 1 December starts in November and is marked across both months.
        Self.press(1, in: harness)
        #expect(Self.selectedLabels(harness) == ["29", "30", "1", "2", "3", "4", "5"])
        #expect(harness.control.selectedWeekOfYear.weekOfYear == 49)
        #expect(harness.control.selectedWeekOfYear.yearForWeekOfYear == 2026)
        #expect(harness.control.graphical.monthView.grid.title == "Dec 2026")
        #expect(harness.receiver.actions == 1)
    }

    @Test func aWeekSetInCodeIsNormalisedAndADayNamesItsWeek() {
        let harness = Self.harness(.weekOfYear)

        harness.control.selectedWeekOfYear = DateComponents(weekOfYear: 60, yearForWeekOfYear: 2026)
        #expect(harness.control.selectedWeekOfYear.weekOfYear == 8)
        #expect(harness.control.selectedWeekOfYear.yearForWeekOfYear == 2027)
        #expect(harness.control.selectedWeekOfYear.era == 1)

        harness.control.selectedWeekOfYear = DateComponents(year: 2026, month: 12, day: 17)
        #expect(Self.selectedLabels(harness).first == "13")
        #expect(harness.receiver.actions == 0)
    }

    // MARK: Pictures

    @Test(arguments: [false, true])
    func theKindsAreDrawnWithTheSelectionTokens(dark: Bool) throws {
        let several = Self.harness(.multipleDates)
        several.control.selectedDates = [Self.day(3), Self.day(8), Self.day(9), Self.day(24)]
        let week = Self.harness(.weekOfYear)
        let suffix = dark ? "-dark" : ""

        // A click, then Command-clicks, then a Shift-click and one Command-click that removes.
        let clicked = Self.harness(.multipleDates)
        for (day, pick) in [
            (3, DaySelection.Days.Pick.only), (8, .toggle), (22, .toggle), (25, .extend), (23, .toggle),
        ] {
            Self.press(day, pick, in: clicked)
        }
        #expect(Self.selectedLabels(clicked) == ["3", "8", "22", "24", "25"])

        try Snapshot.write(several.control.graphical.monthView, named: "month-several-days\(suffix)", dark: dark)
        try Snapshot.write(
            clicked.control.graphical.monthView, named: "month-several-days-command-clicks\(suffix)", dark: dark)
        try Snapshot.write(week.control.graphical.monthView, named: "month-week\(suffix)", dark: dark)
    }
}
