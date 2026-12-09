import AppKit
import MacDatePickerKit
import Testing

@testable import MacDatePicker

/// The minute interval, with the values `UIDatePicker` read back in
/// docs/research/2026-12-ios-controls-behaviour.md.
@Suite struct MinuteIntervalExtensionTests {
    private typealias Harness = FieldHarness

    @Test(arguments: [1, 2, 3, 4, 5, 6, 10, 12, 15, 20, 30])
    func aDivisorOfSixtyUpToThirtyIsAccepted(minutes: Int) {
        let control = MacDatePickerControl(frame: .zero)
        control.minuteInterval = minutes
        #expect(control.minuteInterval == minutes)
    }

    @Test(arguments: [0, 7, 45, 60, -5])
    func anyOtherValueKeepsTheIntervalFromBefore(minutes: Int) {
        let control = MacDatePickerControl(frame: .zero)
        control.minuteInterval = 15
        control.minuteInterval = minutes
        #expect(control.minuteInterval == 15)
    }

    @Test func theDateReadsRoundedDownAndIsStoredAsGiven() {
        let harness = Harness()
        harness.control.minuteInterval = 15
        harness.start(at: Harness.date(2026, 12, 17, 10, 7, 20))

        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 10, 0, 20))
        #expect(harness.text(of: .minute) == "00")

        harness.control.roundsToMinuteInterval = false
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 10, 7, 20))

        harness.control.roundsToMinuteInterval = true
        harness.control.minuteInterval = 1
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 10, 7, 20))
        #expect(harness.receiver.actions == 0)
    }

    @Test func theDateIsClampedThenRoundedAndNeverGoesBelowTheMinimum() {
        let harness = Harness()
        harness.control.minuteInterval = 30
        harness.control.maxDate = Harness.date(2026, 12, 17, 10, 40, 0)
        harness.control.dateValue = Harness.date(2026, 12, 17, 10, 50, 0)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 10, 30, 0))

        harness.control.maxDate = nil
        harness.control.minDate = Harness.date(2026, 12, 17, 10, 10, 0)
        harness.control.dateValue = Harness.date(2026, 12, 17, 10, 5, 0)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 10, 10, 0))
    }

    @Test func theMinuteSegmentAndTheStepperStepByTheInterval() {
        let harness = Harness()
        harness.control.minuteInterval = 15
        harness.field.select(.minute)

        harness.press(.up)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 15, 45))
        harness.control.stepper.press(.down)
        harness.control.stepper.release()
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 15, 30))
        #expect(harness.receiver.actions == 2)

        // The other segments keep their own step.
        harness.field.select(.hour)
        harness.press(.up)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 16, 30))
    }

    @Test func theMinuteHandStopsOnTheIntervalWhileItIsDragged() {
        let harness = Harness()
        harness.control.datePickerStyle = .clockAndCalendar
        harness.control.minuteInterval = 15
        harness.control.layoutSubtreeIfNeeded()
        let clock = harness.control.graphical.clockView
        clock.activeHand = .minute

        // Minute 22 is nearer to 15, and minute 23 to 30.
        clock.moveActiveHand(to: clock.point(atAngle: 22 * 6, distance: 50))
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 15, 15))
        clock.moveActiveHand(to: clock.point(atAngle: 23 * 6, distance: 50))
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 15, 30))
        // Near the top of the hour the hand reads zero, and the hour stays.
        clock.moveActiveHand(to: clock.point(atAngle: 58 * 6, distance: 50))
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 15, 0))
    }

    @Test func aKeyStepsTheMinuteHandToTheNextAllowedMinuteAndCarriesTheHour() {
        let harness = Harness()
        harness.control.datePickerStyle = .clockAndCalendar
        harness.control.minuteInterval = 20
        harness.control.roundsToMinuteInterval = false
        harness.start(at: Harness.date(2026, 12, 17, 15, 47))
        let clock = harness.control.graphical.clockView
        clock.activeHand = .minute

        clock.step(by: 1)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 16, 0))
        clock.step(by: -1)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 15, 40))
        let minute = (clock.accessibilityChildren() as? [NSAccessibilityElement])?[1]
        #expect(minute?.accessibilityPerformIncrement() == true)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 16, 0))
    }
}
