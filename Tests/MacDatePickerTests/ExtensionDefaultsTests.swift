import AppKit
import MacDatePickerKit
import Testing

@testable import MacDatePicker

/// Every extension but the month and year jump is off by default (#190), so a plain replacement of
/// `NSDatePicker` keeps the values, the steps and the sizes of the control without the extensions.
@Suite struct ExtensionDefaultsTests {
    private typealias Harness = FieldHarness

    @Test func theMinuteIntervalIsOneAndNothingIsRounded() {
        let harness = Harness()
        harness.start(at: Harness.date(2026, 12, 17, 10, 7, 29))

        #expect(harness.control.minuteInterval == 1)
        #expect(harness.control.roundsToMinuteInterval)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 10, 7, 29))

        harness.field.select(.minute)
        harness.press(.up)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 10, 8, 29))
    }

    @Test func theSelectionIsTheNativeOneAndNoDayIsRefused() {
        let harness = Harness(.yearMonthDay)
        harness.control.datePickerStyle = .clockAndCalendar
        let month = harness.control.graphical.monthView

        #expect(harness.control.selectionKind == .native)
        #expect(harness.control.canSelectDate == nil)
        #expect(harness.control.dayMark == nil)
        #expect(harness.control.allowsMonthYearJump)
        // After the days, one pop-up button for the month and one for the year.
        let parts = MonthNavigationControl.allCases.count + MonthGrid.dayCount
        #expect((month.accessibilityChildren() ?? []).count == parts + 2)
        harness.control.allowsMonthYearJump = false
        #expect((month.accessibilityChildren() ?? []).count == parts)
        #expect(!month.grid.days.contains { $0.mark != nil })
        #expect(harness.control.selectedDates.isEmpty)
        #expect(harness.control.selectedDate == harness.control.dateValue)

        // A second press keeps the date, and Space and Return are not the month's keys.
        month.press(dayAt: 18)
        #expect(!month.toggleFocusedDay())
        #expect(!month.clearOptionalDate())
        #expect(month.grid.days.filter { $0.rangePosition != nil }.map(\.label) == ["17"])
        #expect(!month.grid.days.contains { !$0.isSelectable })
        #expect(harness.receiver.actions == 0)

        // Command and Shift mean nothing to the native single date: each click selects one day.
        month.press(dayAt: 20, .toggle)
        month.press(dayAt: 22, .extend)
        #expect(month.grid.days.filter { $0.rangePosition != nil }.map(\.label) == ["21"])
        #expect(harness.control.selectedDates.isEmpty)
    }

    @Test func theSizesAreThoseOfTheControlWithoutExtensions() {
        let harness = Harness()
        // The stepper and the gap before it, less the outline the field has no more on that side.
        let text = harness.control.fittingSize
        #expect(text.height == 26)
        #expect(text.width == harness.field.intrinsicContentSize.width + 22)

        harness.control.datePickerStyle = .clockAndCalendar
        #expect(harness.control.intrinsicContentSize == CGSize(width: 459, height: 256))
        harness.control.datePickerElements = .yearMonthDay
        #expect(harness.control.intrinsicContentSize == CGSize(width: 234, height: 256))
    }
}
