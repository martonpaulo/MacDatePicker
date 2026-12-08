import AppKit
import MacDatePickerKit
import Testing

@testable import MacDatePicker

/// Every extension is off by default, so a plain replacement of `NSDatePicker` changes nothing:
/// the values, the steps and the sizes are those of the control without the extensions.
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

    @Test func theSizesAreThoseOfTheControlWithoutExtensions() {
        let harness = Harness()
        let text = harness.control.intrinsicContentSize
        #expect(text.height == 24)
        #expect(text.width == harness.field.intrinsicContentSize.width + 20)

        harness.control.datePickerStyle = .clockAndCalendar
        #expect(harness.control.intrinsicContentSize == CGSize(width: 459, height: 256))
        harness.control.datePickerElements = .yearMonthDay
        #expect(harness.control.intrinsicContentSize == CGSize(width: 234, height: 256))
    }
}
