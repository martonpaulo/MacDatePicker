import AppKit
import MacDatePickerKit
import Testing

@testable import MacDatePicker

/// The countdown duration, with the values `UIDatePicker` read back in
/// docs/research/2026-12-ios-controls-behaviour.md, and the Mac form: a field with a stepper.
@Suite struct CountdownExtensionTests {
    private typealias Harness = FieldHarness

    private static func harness(seconds: TimeInterval = 5400, locale: String = "en_US") -> Harness {
        let harness = Harness(locale: locale)
        harness.control.selectionKind = .countDownTimer
        harness.control.countDownDuration = seconds
        harness.control.sizeToFit()
        harness.control.layoutSubtreeIfNeeded()
        harness.reset()
        return harness
    }

    @Test(arguments: [(3599.0, 3540.0), (86399, 86340), (86400, 86340), (200_000, 86340), (59, 0), (-60, 0)])
    func theDurationIsWholeMinutesFromZeroToTheLargest(set: TimeInterval, read: TimeInterval) {
        let control = MacDatePickerControl(frame: .zero)
        control.countDownDuration = set
        #expect(control.countDownDuration == read)
    }

    @Test func theMinuteIntervalRoundsTheDurationDownAndLosesNothing() {
        let control = MacDatePickerControl(frame: .zero)
        control.minuteInterval = 5

        control.countDownDuration = 420
        #expect(control.countDownDuration == 300)
        control.countDownDuration = 86340
        #expect(control.countDownDuration == 86100)

        control.minuteInterval = 1
        #expect(control.countDownDuration == 86340)
    }

    @Test func theFieldShowsHoursAndMinutesWithoutADayPeriod() {
        let harness = Self.harness()

        #expect(harness.text == "01:30")
        #expect(harness.field.segments.fields == [.hour, .minute])
        #expect(Self.harness(seconds: 50400).text == "14:00")
        #expect(Self.harness(locale: "ar_EG").field.segments.fields == [.hour, .minute])
    }

    @Test func theStepperStepsTheSelectedPartAndSendsTheAction() {
        let harness = Self.harness()

        harness.field.select(.hour)
        harness.control.stepper.press(.up)
        harness.control.stepper.release()
        #expect(harness.control.countDownDuration == 9000)

        harness.field.select(.minute)
        harness.press(.down)
        #expect(harness.control.countDownDuration == 8940)
        #expect(harness.text == "02:29")
        #expect(harness.receiver.actions == 2)
    }

    @Test func theHoursAndTheMinutesWrapAndKeepEachOther() {
        let harness = Self.harness(seconds: 23 * 3600 + 59 * 60)

        harness.field.select(.minute)
        harness.press(.up)
        #expect(harness.text == "23:00")
        harness.field.select(.hour)
        harness.press(.up)
        #expect(harness.text == "00:00")
        harness.press(.down)
        #expect(harness.control.countDownDuration == 23 * 3600)
    }

    @Test func theMinutesStepByTheMinuteInterval() {
        let harness = Self.harness()
        harness.control.minuteInterval = 15
        harness.field.select(.minute)

        harness.press(.up)
        #expect(harness.control.countDownDuration == 6300)
        harness.press(.up)
        #expect(harness.control.countDownDuration == 3600)
    }

    @Test func typedDigitsSetTheDuration() {
        let harness = Self.harness()

        harness.type("12", into: .hour)
        harness.type("45", into: .minute)

        #expect(harness.control.countDownDuration == 12 * 3600 + 45 * 60)
    }

    @Test func theDurationAndTheDateDoNotWriteEachOther() {
        let harness = Self.harness()
        let date = harness.control.dateValue

        harness.field.select(.hour)
        harness.press(.up)
        #expect(harness.control.dateValue == date)

        harness.control.dateValue = Harness.date(2026, 12, 17, 10, 7)
        #expect(harness.control.countDownDuration == 9000)
        #expect(harness.receiver.proposals.isEmpty == false)
    }

    @Test func everyStyleShowsTheFieldAndTheGraphicalOneKeepsTheStepper() {
        let harness = Self.harness()
        let stepperStyle = harness.control.intrinsicContentSize

        harness.control.datePickerStyle = .clockAndCalendar
        #expect(harness.control.intrinsicContentSize == stepperStyle)
        #expect(harness.control.graphical.isHidden && !harness.control.stepper.isHidden)

        harness.control.datePickerStyle = .textField
        #expect(harness.control.stepper.isHidden)
        #expect(harness.control.intrinsicContentSize.width == stepperStyle.width - 20)
    }

    @Test func assistiveTechnologyReadsTheDurationInWordsAndStepsItsParts() throws {
        let harness = Self.harness()
        let parts = harness.field.accessibilityChildren() as? [NSAccessibilityElement] ?? []

        #expect(harness.field.accessibilityValue() as? String == "1 hour, 30 minutes")
        #expect(parts.count == 2)
        #expect(try #require(parts.first).accessibilityPerformIncrement())
        #expect(harness.control.countDownDuration == 9000)
    }

    @Test(arguments: [false, true])
    func theCountdownIsAFieldWithAStepper(dark: Bool) throws {
        let harness = Self.harness()
        harness.field.marksSelectionWithoutKeyWindow = true
        let window = Offscreen.window(holding: harness.control)
        window.makeFirstResponder(harness.field)
        harness.field.select(.minute)

        try Snapshot.write(harness.control, named: "countdown-field\(dark ? "-dark" : "")", dark: dark)
    }
}
