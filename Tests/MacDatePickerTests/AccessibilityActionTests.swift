import AppKit
import MacDatePickerKit
import Testing

@testable import MacDatePicker

/// What assistive technology can do with the month and the clock, and what it reads: the actions
/// keep the limits of a click, and the words come from Foundation (#59).
@Suite struct AccessibilityActionTests {
    private typealias Harness = FieldHarness

    /// December 2026 in the graphical style, with the 18th refused.
    private static func harness(_ kind: MacDatePickerSelectionKind = .native) -> Harness {
        let harness = Harness(.yearMonthDay)
        harness.control.datePickerStyle = .clockAndCalendar
        harness.control.selectionKind = kind
        let calendar = harness.calendar
        harness.control.canSelectDate = { calendar.component(.day, from: $0) != 18 }
        harness.control.layoutSubtreeIfNeeded()
        harness.reset()
        return harness
    }

    private static func elements(of month: MonthView) -> [NSAccessibilityElement] {
        month.accessibilityChildren() as? [NSAccessibilityElement] ?? []
    }

    /// The element of a day, by the words of its date.
    private static func day(_ words: String, in month: MonthView) throws -> NSAccessibilityElement {
        try #require(
            elements(of: month).dropFirst(MonthNavigationControl.allCases.count).first {
                $0.accessibilityLabel()?.contains(words) ?? false
            })
    }

    @Test(arguments: [MacDatePickerSelectionKind.native, .optionalDate, .multipleDates, .weekOfYear])
    func aPressOnARefusedDayChangesNothing(kind: MacDatePickerSelectionKind) throws {
        let harness = Self.harness(kind)
        let control = harness.control
        let before = (control.dateValue, control.selectedDate, control.selectedDates, control.selectedWeekOfYear)
        let refused = try Self.day("December 18, 2026", in: control.graphical.monthView)

        #expect(!refused.isAccessibilityEnabled())
        _ = refused.accessibilityPerformPress()

        #expect(control.dateValue == before.0)
        #expect(control.selectedDate == before.1)
        #expect(control.selectedDates == before.2)
        #expect(control.selectedWeekOfYear == before.3)
        #expect(harness.receiver.actions == 0)
    }

    @Test func aPressOnAnAllowedDayStillPicksIt() throws {
        let harness = Self.harness()
        let allowed = try Self.day("December 21, 2026", in: harness.control.graphical.monthView)

        #expect(allowed.accessibilityPerformPress())
        #expect(harness.control.dateValue == Harness.date(2026, 12, 21))
        #expect(harness.receiver.actions == 1)
    }

    @Test func anArrowWithNoMonthToGoToIsReportedDisabled() {
        let harness = Self.harness()
        let month = harness.control.graphical.monthView
        let arrows = { Self.elements(of: month).prefix(MonthNavigationControl.allCases.count) }
        #expect(arrows().allSatisfy { $0.isAccessibilityEnabled() })

        harness.control.minDate = Harness.date(2026, 12, 1, 0, 0, 0)
        harness.control.maxDate = Harness.date(2026, 12, 31, 0, 0, 0)

        let enabled = arrows().map { $0.isAccessibilityEnabled() }
        #expect(enabled.count == 3)
        #expect(enabled[MonthNavigationControl.previous.rawValue] == false)
        #expect(enabled[MonthNavigationControl.today.rawValue] == true)
        #expect(enabled[MonthNavigationControl.next.rawValue] == false)
    }

    @Test func theLabelOfTodaySaysSoInTheWordsOfFoundation() throws {
        let harness = Self.harness()
        harness.control.graphical.model.today = Harness.date(2026, 12, 9)
        let month = harness.control.graphical.monthView

        let today = try Self.day("December 9, 2026", in: month)
        let other = try Self.day("December 10, 2026", in: month)
        #expect(today.accessibilityLabel() == "Today, Wednesday, December 9, 2026")
        #expect(other.accessibilityLabel() == "Thursday, December 10, 2026")
    }

    @Test func aDurationHasItsLengthInWordsAsTheValueDescription() {
        let harness = Harness(locale: "en_US")
        harness.control.selectionKind = .duration
        harness.control.duration = 3_723

        #expect(harness.control.accessibilityValueDescription() == "1 hour, 2 minutes, 3 seconds")
    }

    @Test func atTwelveAPressOnTheHourHandTakesTheHourHand() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let noon = calendar.date(from: DateComponents(year: 2026, month: 12, day: 17, hour: 12)) ?? .distantPast
        let clock = ClockView(
            model: ClockView.Model(date: noon, calendar: calendar, locale: Locale(identifier: "en_US")))
        clock.frame.size = ClockMetrics.size

        #expect(clock.hand(at: clock.point(atAngle: 0, distance: ClockMetrics.hourHand.length / 2)) == .hour)
        let pastTheHourHand = (ClockMetrics.hourHand.length + ClockMetrics.minuteHand.length) / 2
        #expect(clock.hand(at: clock.point(atAngle: 0, distance: pastTheHourHand)) == .minute)
    }
}
