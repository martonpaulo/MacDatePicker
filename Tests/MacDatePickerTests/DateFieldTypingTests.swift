import AppKit
import MacDatePickerKit
import Testing

@testable import MacDatePicker

/// Typing into a segment, with the values observed on the native control
/// (docs/research/2026-12-native-picker-internals.md). «Waiting» means the segment shows the
/// digit and `dateValue` has not changed.
@Suite struct DateFieldTypingTests {
    private typealias Harness = FieldHarness

    private static let start = Harness.date(2026, 12, 17)

    @Test func aDigitThatCanStartALargerValueWaits() {
        for (part, digit) in [(DateFieldPart.month, "1"), (.day, "3"), (.hour, "1")] {
            let harness = Harness()
            harness.type(digit, into: part)

            #expect(harness.text(of: part) == digit)
            #expect(harness.control.dateValue == Self.start && harness.receiver.actions == 0)
            #expect(harness.time.delays == [1])
        }
    }

    @Test func aDigitThatCannotIsFinalAtOnceAndTheSelectionStays() {
        let harness = Harness()

        harness.type("2", into: .month)
        #expect(harness.control.dateValue == Harness.date(2026, 2, 17) && harness.receiver.actions == 1)
        #expect(harness.field.selectedPart == .month)
        harness.type("5", into: .day)
        #expect(harness.control.dateValue == Harness.date(2026, 2, 5) && harness.receiver.actions == 2)
        harness.type("2", into: .hour)
        #expect(harness.control.dateValue == Harness.date(2026, 2, 5, 14) && harness.receiver.actions == 3)
    }

    @Test func theSecondDigitMakesTheValueFinal() {
        let harness = Harness()

        harness.type("11", into: .month)

        #expect(harness.control.dateValue == Harness.date(2026, 11, 17) && harness.receiver.actions == 1)
    }

    @Test func aSecondDigitThatMakesNoValueIsDropped() {
        let harness = Harness()

        harness.type("13", into: .month)

        #expect(harness.text(of: .month) == "1")
        #expect(harness.control.dateValue == Self.start && harness.receiver.actions == 0)
    }

    @Test func whetherADigitWaitsDependsOnTheMonthShown() {
        let harness = Harness()
        harness.start(at: Harness.date(2027, 2, 10))

        harness.type("3", into: .day)

        #expect(harness.control.dateValue == Harness.date(2027, 2, 3) && harness.receiver.actions == 1)
    }

    @Test func aCompleteValueTakesNoDigitUntilTheDelayEndsOrTheSelectionMoves() {
        let harness = Harness()
        harness.type("11", into: .month)

        harness.type("2")
        harness.press(.delete)
        #expect(harness.control.dateValue == Harness.date(2026, 11, 17) && harness.text(of: .month) == "11")

        harness.time.fire()
        harness.type("2")
        #expect(harness.control.dateValue == Harness.date(2026, 2, 17))

        harness.press(.right, .left)
        harness.type("4")
        #expect(harness.control.dateValue == Harness.date(2026, 4, 17))
    }

    @Test func aWaitingDigitBecomesFinalWhenTheDelayEnds() {
        let harness = Harness()
        harness.type("1", into: .month)

        harness.time.fire()

        #expect(harness.control.dateValue == Harness.date(2026, 1, 17) && harness.receiver.actions == 1)
        #expect(harness.time.delays.isEmpty)
    }

    @Test func aWaitingDigitBecomesFinalBeforeAKeyDoesItsOwnWork() {
        for key in [DateFieldKey.right, .left, .tab, .confirm] {
            let harness = Harness()
            harness.type("1", into: .month)
            #expect(harness.press(key))
            #expect(harness.control.dateValue == Harness.date(2026, 1, 17) && harness.receiver.actions == 1)
            #expect(harness.time.delays.isEmpty)
        }
        let harness = Harness()
        harness.type("1", into: .month)
        harness.press(.up)
        // The digit, then the step: two actions.
        #expect(harness.control.dateValue == Harness.date(2026, 2, 17) && harness.receiver.actions == 2)
    }

    @Test func aWaitingDigitBecomesFinalWhenTheFocusLeaves() {
        let harness = Harness()
        let window = Offscreen.window(holding: harness.control)
        #expect(window.makeFirstResponder(harness.field))
        harness.type("1", into: .month)

        #expect(window.makeFirstResponder(nil))

        #expect(harness.control.dateValue == Harness.date(2026, 1, 17) && harness.receiver.actions == 1)
    }

    @Test func aZeroWaitsAndGivesTheOldValueBack() {
        for part in [DateFieldPart.hour, .month, .day, .year] {
            let harness = Harness()
            harness.type("0", into: part)
            #expect(harness.text(of: part) == "0")

            harness.time.fire()

            #expect(harness.text == "12/17/2026, 3:30:20\u{202F}PM" && harness.receiver.actions == 0)
        }
    }

    @Test func theYearTakesFourDigitsFromTheLeft() {
        let harness = Harness()
        harness.field.select(.year)
        var shown: [String?] = []

        for digit in "2027" {
            harness.type(String(digit))
            shown.append(harness.text(of: .year))
        }
        harness.type("9")

        #expect(shown == ["2", "20", "202", "2027"])
        #expect(harness.control.dateValue == Harness.date(2027, 12, 17) && harness.receiver.actions == 1)
    }

    @Test func aShortYearIsTakenAsTypedWithNoCentury() {
        let harness = Harness()

        harness.type("99", into: .year)
        harness.press(.left)

        #expect(harness.calendar.component(.year, from: harness.control.dateValue) == 99)
    }

    @Test func deleteRemovesTheLastDigitAndTheOldValueComesBack() {
        let harness = Harness()
        harness.field.select(.day)

        harness.press(.delete)
        #expect(harness.text(of: .day) == "1")
        harness.press(.delete)
        #expect(harness.text(of: .day)?.isEmpty == true)
        #expect(harness.control.dateValue == Self.start && harness.receiver.proposals.isEmpty)

        harness.press(.right)
        // No action, and the delegate is asked once.
        #expect(harness.text(of: .day) == "17")
        #expect(harness.receiver.actions == 0 && harness.receiver.proposals.count == 1)
    }

    @Test func forwardDeleteDoesNothingAndIsConsumed() {
        let harness = Harness()

        #expect(harness.press(.forwardDelete))
        #expect(harness.text == "12/17/2026, 3:30:20\u{202F}PM" && harness.receiver.proposals.isEmpty)
    }

    @Test func theLettersOfAMAndPMSetTheHalfOfTheDayFromAnySegment() {
        let harness = Harness()

        harness.type("a", into: .dayPeriod)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 3) && harness.receiver.actions == 1)
        // The half already set: no action.
        harness.type("A")
        #expect(harness.receiver.actions == 1)
        harness.type("P", into: .month)
        #expect(harness.control.dateValue == Self.start && harness.receiver.actions == 2)
    }

    @Test func theLettersDoNothingWithoutAnAMPMSegment() {
        let day = Harness(.yearMonthDay)
        let german = Harness(locale: "de_DE")

        #expect(!day.press(.character("a")))
        // The native field moves a 24-hour hour by 12 here; the package ignores the letter.
        #expect(!german.press(.character("a")))
        #expect(german.control.dateValue == Self.start)
    }

    @Test func aDigitOrDeleteOnAMPMIsConsumedAndChangesNothing() {
        let harness = Harness()
        harness.field.select(.dayPeriod)

        #expect(harness.press(.character("1")) && harness.press(.delete))
        #expect(harness.field.entry == nil && harness.receiver.proposals.isEmpty)
    }

    @Test func aTwentyFourHourFieldTypesTheWholeDay() {
        let harness = Harness(locale: "de_DE")

        harness.type("23", into: .hour)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 23))

        harness.time.fire()
        harness.type("25")
        #expect(harness.text(of: .hour) == "2")
        harness.time.fire()
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 2) && harness.text(of: .hour) == "02")

        harness.type("0")
        harness.time.fire()
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 0) && harness.text(of: .hour) == "00")
    }

    @Test func theLocalesDigitsAndLatinDigitsAreBothTaken() {
        let harness = Harness(.yearMonthDay, locale: "ar_SA@calendar=gregorian;numbers=arab")

        harness.type("٢٥", into: .day)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 25))
        harness.time.fire()
        harness.type("1")
        #expect(harness.text(of: .day) == "١")
        harness.type("4")
        #expect(harness.control.dateValue == Harness.date(2026, 12, 14))
    }
}
