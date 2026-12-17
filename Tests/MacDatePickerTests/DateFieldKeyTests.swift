import AppKit
import MacDatePickerKit
import Testing

@testable import MacDatePicker

/// The keys of the field, with the values observed on the native control
/// (docs/research/2026-12-native-picker-internals.md).
@Suite struct DateFieldKeyTests {
    private typealias Harness = FieldHarness

    // MARK: Moving between segments

    @Test func rightAndLeftMoveBetweenSegmentsAndWrapAtTheEnds() {
        let harness = Harness()
        #expect(harness.field.selectedPart == .month)

        harness.press(.right)
        #expect(harness.field.selectedPart == .day)
        harness.press(.left, .left)
        #expect(harness.field.selectedPart == .dayPeriod)
        harness.press(.right)
        #expect(harness.field.selectedPart == .month)
        #expect(harness.receiver.actions == 0)
    }

    @Test func tabMovesBetweenSegmentsAndLeavesOnlyAtTheEnds() {
        let harness = Harness(.yearMonthDay)

        #expect(!harness.press(.backTab))
        #expect(harness.press(.tab) && harness.field.selectedPart == .day)
        #expect(harness.press(.tab) && harness.field.selectedPart == .year)
        #expect(!harness.press(.tab))
        #expect(harness.field.selectedPart == .year)
        #expect(harness.press(.backTab) && harness.field.selectedPart == .day)
    }

    @Test func theSixSeparatorCharactersAndNoOtherMoveToTheNextSegment() {
        let harness = Harness(.yearMonthDay)

        for character in "/-.,: " {
            harness.field.select(.month)
            #expect(harness.press(.character(character)))
            #expect(harness.field.selectedPart == .day)
        }
        // On the last segment nothing happens.
        harness.field.select(.year)
        #expect(harness.press(.character("/")))
        #expect(harness.field.selectedPart == .year)
    }

    @Test func returnAndUnknownLettersGoToTheNextResponder() {
        let harness = Harness()

        #expect(!harness.press(.confirm))
        #expect(!harness.press(.character("x")))
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17))
    }

    @Test func aRealKeyEventReachesTheSameRules() throws {
        let harness = Harness()
        let arrow = String(Character(try #require(Unicode.Scalar(NSEvent.SpecialKey.rightArrow.rawValue))))
        let event = try #require(
            NSEvent.keyEvent(
                with: .keyDown, location: .zero, modifierFlags: [.shift], timestamp: 0, windowNumber: 0,
                context: nil, characters: arrow, charactersIgnoringModifiers: arrow, isARepeat: false, keyCode: 0))

        // Shift with an arrow is the arrow alone.
        #expect(DateFieldKey(event) == .right)
        harness.field.keyDown(with: event)
        #expect(harness.field.selectedPart == .day)
    }

    @Test func theFocusKeepsTheSegmentSelectedBefore() {
        let harness = Harness()
        let window = Offscreen.window(holding: harness.control)

        #expect(window.makeFirstResponder(harness.field))
        harness.press(.right, .right)
        #expect(window.makeFirstResponder(nil))
        #expect(!harness.field.isFocused)
        #expect(window.makeFirstResponder(harness.field))

        #expect(harness.field.isFocused && harness.field.selectedPart == .year)
    }

    // MARK: Stepping

    /// One step of one segment from one date, as observed natively.
    private static func step(
        _ part: DateFieldPart, _ key: DateFieldKey = .up, from start: Date,
        _ elements: NSDatePicker.ElementFlags = [.yearMonthDay, .hourMinuteSecond]
    ) -> Date {
        let harness = Harness(elements)
        harness.start(at: start)
        harness.field.select(part)
        harness.press(key)
        #expect(harness.receiver.actions == 1 && harness.receiver.proposals.count == 1)
        return harness.control.dateValue
    }

    @Test func aStepCarriesIntoTheNextLargerSegment() {
        #expect(Self.step(.month, from: Harness.date(2026, 12, 17)) == Harness.date(2027, 1, 17))
        #expect(Self.step(.day, from: Harness.date(2026, 12, 31)) == Harness.date(2027, 1, 1))
        #expect(Self.step(.day, from: Harness.date(2027, 2, 28)) == Harness.date(2027, 3, 1))
        #expect(Self.step(.hour, from: Harness.date(2026, 12, 17, 11)) == Harness.date(2026, 12, 17, 12))
        #expect(Self.step(.hour, from: Harness.date(2026, 12, 17, 23)) == Harness.date(2026, 12, 18, 0))
        #expect(Self.step(.minute, from: Harness.date(2026, 12, 17, 23, 59)) == Harness.date(2026, 12, 18, 0, 0))
        #expect(Self.step(.second, from: Harness.date(2026, 12, 17, 23, 59, 59)) == Harness.date(2026, 12, 18, 0, 0, 0))
    }

    @Test func aDayTheNewMonthLacksIsClampedAndNotRemembered() {
        let harness = Harness()
        harness.start(at: Harness.date(2027, 1, 31))

        harness.press(.up)
        #expect(harness.control.dateValue == Harness.date(2027, 2, 28))
        harness.press(.up)
        #expect(harness.control.dateValue == Harness.date(2027, 3, 28))
    }

    @Test func aStepOfTheYearFromALeapDayGivesTheTwentyEighth() {
        let harness = Harness()
        harness.start(at: Harness.date(2028, 2, 29))
        harness.field.select(.year)

        harness.press(.up)
        #expect(harness.control.dateValue == Harness.date(2029, 2, 28))
        harness.press(.down)
        #expect(harness.control.dateValue == Harness.date(2028, 2, 28))
    }

    @Test func aStepOfAMPMStaysOnTheSameDay() {
        #expect(Self.step(.dayPeriod, from: Harness.date(2026, 12, 17)) == Harness.date(2026, 12, 17, 3))
        #expect(Self.step(.dayPeriod, .down, from: Harness.date(2026, 12, 17, 3)) == Harness.date(2026, 12, 17, 15))
    }

    @Test func aStepNeverClearsAPartThatIsNotShown() {
        let shown: NSDatePicker.ElementFlags = [.yearMonthDay, .hourMinute]

        #expect(Self.step(.minute, from: Harness.date(2026, 12, 17), shown) == Harness.date(2026, 12, 17, 15, 31, 20))
        #expect(Self.step(.month, from: Harness.date(2027, 1, 31), .yearMonth) == Harness.date(2027, 2, 28))
        #expect(
            Self.step(.minute, from: Harness.date(2026, 12, 17, 23, 59), .hourMinute)
                == Harness.date(2026, 12, 18, 0, 0))
    }

    @Test func aStepInRangeModeMovesTheStartAndKeepsTheLength() {
        let harness = Harness()
        harness.control.datePickerMode = .range
        harness.control.timeInterval = 3600
        harness.field.select(.day)

        harness.press(.up)

        #expect(harness.control.dateValue == Harness.date(2026, 12, 18))
        #expect(harness.control.timeInterval == 3600)
    }

    @Test func theEraOfAJapaneseFieldStepsByCalendarAndTakesNoDigit() {
        let harness = Harness(.yearMonthDay, locale: "ja_JP", calendar: .japanese)
        #expect(harness.field.segments.fields.first == .era)
        harness.field.select(.era)

        harness.type("5")
        #expect(harness.field.entry == nil && harness.text(of: .era) == "R")

        harness.press(.down)
        // Reiwa 8 becomes Heisei 8: the era changes and the year's number stays.
        #expect(harness.text(of: .era) == "H" && harness.text(of: .year) == "8")
    }

    // MARK: Limits and the delegate

    private static func limited() -> Harness {
        let harness = Harness()
        harness.control.minDate = Harness.date(2026, 12, 10)
        harness.control.maxDate = Harness.date(2026, 12, 20)
        harness.reset()
        return harness
    }

    @Test func aStepAtTheLimitChangesNothingAndStillAsksTheDelegate() {
        let harness = Self.limited()
        harness.start(at: Harness.date(2026, 12, 20))
        harness.field.select(.day)

        harness.press(.up)

        #expect(harness.control.dateValue == Harness.date(2026, 12, 20))
        #expect(harness.receiver.actions == 0 && harness.receiver.proposals.count == 1)
    }

    @Test func aStepPastTheLimitIsClampedAndNotRefused() {
        let harness = Self.limited()

        harness.press(.up)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 20))
        #expect(harness.receiver.actions == 1)
        harness.press(.down)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 10))
    }

    @Test func aTypedDayOutsideTheLimitsGivesTheLimit() {
        let harness = Self.limited()

        harness.type("25", into: .day)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 20))
        harness.field.select(.month)
        harness.type("5", into: .day)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 10))
    }

    @Test func aTypedMonthThatTheLimitsClampBackSendsNoAction() {
        let harness = Self.limited()
        harness.start(at: Harness.date(2026, 12, 20))

        harness.type("2", into: .month)

        // February is before the minimum, which is not the date before: one change. Typing it
        // again gives the same date and no action.
        #expect(harness.control.dateValue == Harness.date(2026, 12, 10))
        harness.reset()
        harness.field.select(.day)
        harness.type("2", into: .month)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 10))
        #expect(harness.receiver.actions == 0)
    }

    @Test func theDelegatesDateWinsInTheField() {
        let harness = Harness(.yearMonthDay)
        harness.receiver.replacement = Harness.date(2026, 12, 3)

        harness.press(.up)

        #expect(harness.text == "12/03/2026")
    }
}
