import Foundation
import Testing

@testable import MacDatePickerKit

@Suite struct DurationFieldTests {
    private static let english = Locale(identifier: "en_US")
    private static let hour = TimeInterval(DurationField.secondsPerHour)
    private static let minute = TimeInterval(DurationField.secondsPerMinute)

    private static func field(
        _ hours: Int, _ minutes: Int, _ seconds: Int, longest: TimeInterval = DurationField.defaultLongest,
        interval: MinuteInterval = .standard, locale: Locale = english
    ) -> DurationField {
        DurationField(
            seconds: TimeInterval(hours) * hour + TimeInterval(minutes) * minute + TimeInterval(seconds),
            longest: longest, interval: interval, locale: locale)
    }

    private static func parts(_ field: DurationField) -> [Int] { [field.hours, field.minutes, field.seconds] }

    // MARK: - Value

    @Test func theDefaultIsZero() {
        let field = DurationField(locale: Self.english)

        #expect(field.duration == 0)
        #expect(Self.parts(field) == [0, 0, 0])
        #expect(field.longest == 86_399)
    }

    @Test func theDurationSplitsIntoHoursMinutesAndSeconds() {
        #expect(Self.parts(DurationField(seconds: 3_723, locale: Self.english)) == [1, 2, 3])
    }

    @Test func theDurationStaysFromZeroToTheLongest() {
        #expect(DurationField(seconds: -60, locale: Self.english).duration == 0)
        #expect(DurationField(seconds: .nan, locale: Self.english).duration == 0)
        #expect(DurationField(seconds: .infinity, locale: Self.english).duration == 86_399)
        #expect(DurationField(seconds: 5_000, longest: 3_600, locale: Self.english).duration == 3_600)
        #expect(DurationField(seconds: 12.9, locale: Self.english).duration == 12)
    }

    @Test func anInvalidLongestGivesTheDefaultAndAHugeOneTheLargest() {
        #expect(DurationField(longest: -1, locale: Self.english).longest == DurationField.defaultLongest)
        #expect(DurationField(longest: .nan, locale: Self.english).longest == DurationField.defaultLongest)
        #expect(DurationField(longest: .infinity, locale: Self.english).longest == DurationField.defaultLongest)
        #expect(DurationField(longest: 1e12, locale: Self.english).longest == DurationField.largestLongest)
        #expect(DurationField(longest: 0, locale: Self.english).longest == 0)
    }

    @Test func theMinutesMoveDownToTheIntervalAndTheSecondsStay() {
        let field = Self.field(1, 17, 42, interval: MinuteInterval(5))

        #expect(Self.parts(field) == [1, 15, 42])
        #expect(Self.field(0, 0, 0, longest: 3_599, interval: MinuteInterval(15)).longest == 45 * Self.minute + 59)
    }

    // MARK: - Stepping

    @Test func eachPartStepsByItsUnit() {
        let field = Self.field(1, 2, 3)

        #expect(Self.parts(field.stepped(.hours, .up)) == [2, 2, 3])
        #expect(Self.parts(field.stepped(.minutes, .down)) == [1, 1, 3])
        #expect(Self.parts(field.stepped(.seconds, .up)) == [1, 2, 4])
    }

    @Test func aStepCarriesIntoTheNextLargerPart() {
        #expect(Self.parts(Self.field(0, 0, 59).stepped(.seconds, .up)) == [0, 1, 0])
        #expect(Self.parts(Self.field(0, 59, 30).stepped(.minutes, .up)) == [1, 0, 30])
        #expect(Self.parts(Self.field(1, 0, 0).stepped(.seconds, .down)) == [0, 59, 59])
    }

    @Test func aStepStopsAtZeroAndAtTheLongest() {
        #expect(Self.field(0, 30, 0).stepped(.hours, .down).duration == 0)
        #expect(Self.field(0, 0, 0).stepped(.seconds, .down).duration == 0)
        #expect(Self.field(23, 30, 0).stepped(.hours, .up).duration == DurationField.defaultLongest)
        #expect(Self.field(0, 0, 0, longest: 90).stepped(.minutes, .up).stepped(.minutes, .up).duration == 90)
    }

    @Test func theMinutesStepByTheIntervalWithCarry() {
        let field = Self.field(1, 55, 10, interval: MinuteInterval(5))

        #expect(Self.parts(field.stepped(.minutes, .up)) == [2, 0, 10])
        #expect(Self.parts(field.stepped(.minutes, .down)) == [1, 50, 10])
        #expect(Self.parts(Self.field(23, 50, 0, interval: MinuteInterval(15)).stepped(.minutes, .up)) == [23, 45, 59])
    }

    // MARK: - Typing

    @Test func twoDigitsFillTheMinutes() {
        let field = Self.field(1, 2, 3)
        let first = field.typing("4", into: .minutes)

        #expect(first?.entry == DurationField.Entry(part: .minutes, value: 4, count: 1))
        #expect(first.map { Self.parts($0.field) } == [1, 4, 3])
        let second = first?.field.typing("5", into: .minutes, after: first?.entry)
        #expect(second?.entry == nil)
        #expect(second.map { Self.parts($0.field) } == [1, 45, 3])
    }

    @Test func aDigitThatCanOnlyExceedTheLargestFillsThePartAtOnce() {
        let typed = Self.field(0, 0, 0).typing("7", into: .seconds)

        #expect(typed?.entry == nil)
        #expect(typed?.field.seconds == 7)
    }

    @Test func aDigitThatMakesNoValueIsDropped() {
        let first = Self.field(0, 0, 0).typing("2", into: .hours)
        let typed = first?.field.typing("5", into: .hours, after: first?.entry)

        #expect(typed?.field.hours == 2)
        #expect(typed?.entry == DurationField.Entry(part: .hours, value: 2, count: 1))
    }

    @Test func theHoursTakeTheDigitsOfTheLongest() {
        let field = Self.field(0, 0, 0, longest: 120 * Self.hour)

        #expect(field.digitCount(of: .hours) == 3)
        #expect(Self.field(0, 0, 0).digitCount(of: .hours) == 2)
        let one = field.typing("1", into: .hours)
        let two = one?.field.typing("2", into: .hours, after: one?.entry)
        let dropped = two?.field.typing("5", into: .hours, after: two?.entry)
        let three = two?.field.typing("0", into: .hours, after: two?.entry)
        #expect(dropped?.field.hours == 12)
        #expect(two?.entry == DurationField.Entry(part: .hours, value: 12, count: 2))
        #expect(three?.field.hours == 120)
        #expect(three?.entry == nil)
    }

    @Test func aTypedValueStaysInsideTheLongest() {
        let first = Self.field(1, 0, 0, longest: 90 * Self.minute).typing("4", into: .minutes)
        let second = first?.field.typing("5", into: .minutes, after: first?.entry)

        #expect(second?.field.duration == 90 * Self.minute)
    }

    @Test func aTypedMinuteMovesDownToTheInterval() {
        let first = Self.field(0, 0, 0, interval: MinuteInterval(15)).typing("2", into: .minutes)
        let second = first?.field.typing("9", into: .minutes, after: first?.entry)

        #expect(second?.field.minutes == 15)
    }

    @Test func aLetterTypesNothingAndADigitOfTheLocaleCounts() {
        #expect(Self.field(0, 0, 0).typing("a", into: .minutes) == nil)
        #expect(Self.field(0, 0, 0).typing("٧", into: .seconds)?.field.seconds == 7)
    }

    @Test func deleteRemovesTheLastDigitAndCommittingNothingKeepsTheValue() {
        let field = Self.field(0, 17, 0)
        let once = field.deleting(in: .minutes)
        let twice = field.deleting(in: .minutes, after: once)

        #expect(once == DurationField.Entry(part: .minutes, value: 1, count: 1))
        #expect(twice == DurationField.Entry(part: .minutes, value: 0, count: 0))
        #expect(field.committing(twice) == field)
        #expect(field.committing(once).minutes == 1)
        #expect(field.text(of: once) == "1")
    }

    // MARK: - Text

    @Test func anEnglishDurationReadsHoursMinutesSecondsWithColons() {
        let field = Self.field(1, 2, 3)

        #expect(field.parts == [.hours, .minutes, .seconds])
        #expect(field.segments.map(\.text) == ["1", ":", "02", ":", "03"])
        #expect(field.text == "1:02:03")
        #expect(field.isRightToLeft == false)
    }

    @Test func theSeparatorsComeFromTheLocale() {
        let finnish = Self.field(1, 2, 3, locale: Locale(identifier: "fi_FI"))

        #expect(finnish.text == "1.02.03")
        #expect(finnish.parts == [.hours, .minutes, .seconds])
    }

    @Test func anArabicDurationUsesItsDigitsAndReadsRightToLeft() {
        let field = Self.field(1, 2, 3, locale: Locale(identifier: "ar_EG"))

        #expect(field.parts == [.hours, .minutes, .seconds])
        #expect(field.isRightToLeft)
        #expect(field.segments.first { $0.part == .minutes }?.text == "٠٢")
        #expect(field.text(of: DurationField.Entry(part: .seconds, value: 4, count: 1)) == "٤")
    }

    @Test func hoursPastADayStayInTheHours() {
        #expect(Self.field(120, 0, 5, longest: DurationField.largestLongest).text == "120:00:05")
    }

    @Test func eachPartHasOneWidthForEveryValue() {
        let field = Self.field(1, 2, 3)

        #expect(field.possibleTexts(of: .minutes).count == 10)
        #expect(field.possibleTexts(of: .minutes).allSatisfy { $0.count == 2 })
        #expect(field.possibleTexts(of: .hours).allSatisfy { $0.count == 2 })
    }

    @Test func aThousandHoursAreOnePartWithNoGroupingSeparator() {
        let field = Self.field(1_234, 56, 7, longest: DurationField.largestLongest)

        #expect(field.parts == [.hours, .minutes, .seconds])
        #expect(field.segments.map(\.text) == ["1234", ":", "56", ":", "07"])
        #expect(Self.parts(field.stepped(.hours, .up)) == [1_235, 56, 7])
    }

    // MARK: - The field view

    @Test func thePartsAreTheHourMinuteAndSecondSegmentsOfTheField() {
        let field = Self.field(1, 2, 3)

        #expect(field.fieldSegments.map(\.field) == [.hour, nil, .minute, nil, .second])
        #expect(field.fieldSegments.map(\.text) == field.segments.map(\.text))
        #expect(DurationField.Part(.minute) == .minutes && DurationField.Part(.day) == nil)
    }

    @Test func aPastedTextOfThreeNumbersIsADuration() {
        let field = Self.field(1, 2, 3, longest: 10 * Self.hour)

        #expect(field.pasting("4:05:06").map(Self.parts) == [4, 5, 6])
        #expect(field.pasting(" 4.05.06 ").map(Self.parts) == [4, 5, 6])
        #expect(field.pasting("\u{664}:\u{660}\u{665}:\u{660}\u{666}").map(Self.parts) == [4, 5, 6])
        // Past the longest duration it stops there.
        #expect(field.pasting("12:00:00")?.duration == 10 * Self.hour)
        for text in ["", "4:05", "1:2:3:4", "4:60:00", "4:00:75", "soon", "99999999999999999999:00:00"] {
            #expect(field.pasting(text) == nil, "\(text)")
        }
    }
}
