import Foundation
import Testing

@testable import MacDatePickerKit

@Suite struct DateFieldEditingTests {
    private static func editing(
        _ date: Date,
        _ elements: DatePickerElements,
        locale: String = "en_US"
    ) -> DateFieldEditing {
        DateFieldEditing(
            DateFieldSegments(
                date: date, elements: elements, calendar: Fixtures.calendar(), locale: Locale(identifier: locale),
                timeZone: .gmt))
    }

    private let afternoon = Fixtures.date(2026, 12, 8, 14, 30)

    /// Types each character in turn into one segment, as a person does.
    private static func type(
        _ text: String,
        into field: DateFieldSegments.Field,
        from date: Date,
        _ elements: DatePickerElements,
        locale: String = "en_US"
    ) -> DateFieldEditing.Typed? {
        var typed: DateFieldEditing.Typed?
        for character in text {
            let current = typed?.date ?? date
            typed = editing(current, elements, locale: locale).typing(character, into: field, after: typed?.entry)
        }
        return typed
    }

    // MARK: - Stepping

    @Test func steppingTheMinuteFollowsTheIntervalAndKeepsTheHour() {
        let editing = Self.editing(Fixtures.date(2026, 12, 8, 14, 57), .hourMinute)

        #expect(editing.stepped(.minute, .up, interval: MinuteInterval(15)) == Fixtures.date(2026, 12, 8, 14, 0))
        #expect(editing.stepped(.minute, .down, interval: MinuteInterval(15)) == Fixtures.date(2026, 12, 8, 14, 45))
    }

    @Test func steppingWithTheDefaultIntervalIsTheNativeStep() {
        let editing = Self.editing(afternoon, [.yearMonthDay, .hourMinute])

        #expect(editing.stepped(.minute, .up) == Fixtures.date(2026, 12, 8, 14, 31))
        #expect(editing.stepped(.day, .down) == Fixtures.date(2026, 12, 7, 14, 30))
    }

    @Test func steppingTheMinuteSkipsMinutesOutsideTheAllowedDates() {
        let allowed = Fixtures.date(2026, 12, 8, 14, 20)...Fixtures.date(2026, 12, 8, 14, 50)
        let editing = Self.editing(Fixtures.date(2026, 12, 8, 14, 45), .hourMinute)

        #expect(
            editing.stepped(.minute, .up, interval: MinuteInterval(15), allowed: allowed)
                == Fixtures.date(2026, 12, 8, 14, 30))
    }

    // MARK: - Typing

    @Test func twoDigitsFillTheMonthAndTheFocusMovesOn() {
        let first = Self.type("1", into: .month, from: afternoon, .yearMonthDay)
        let both = Self.type("11", into: .month, from: afternoon, .yearMonthDay)

        #expect(first?.date == Fixtures.date(2026, 1, 8, 14, 30))
        #expect(first?.entry == DateFieldEditing.Entry(field: .month, value: 1, count: 1))
        #expect(both?.date == Fixtures.date(2026, 11, 8, 14, 30))
        #expect(both?.entry == nil)
    }

    @Test func aDigitThatCannotBeFollowedFillsTheSegmentAtOnce() {
        let typed = Self.type("4", into: .day, from: afternoon, .yearMonthDay)

        #expect(typed?.date == Fixtures.date(2026, 12, 4, 14, 30))
        #expect(typed?.entry == nil)
    }

    @Test func aSecondDigitThatMakesNoValueIsDroppedAndTheFirstKeepsWaiting() {
        let february = Fixtures.date(2027, 2, 10)
        let month = Self.type("13", into: .month, from: afternoon, .yearMonthDay)
        let day = Self.type("29", into: .day, from: february, .yearMonthDay)
        let hour = Self.type("25", into: .hour, from: afternoon, .hourMinute, locale: "de_DE")

        #expect(month?.entry == DateFieldEditing.Entry(field: .month, value: 1, count: 1))
        #expect(month?.date == Fixtures.date(2026, 1, 8, 14, 30))
        #expect(day?.entry == DateFieldEditing.Entry(field: .day, value: 2, count: 1))
        #expect(day?.date == Fixtures.date(2027, 2, 2))
        #expect(hour?.entry == DateFieldEditing.Entry(field: .hour, value: 2, count: 1))
        #expect(hour?.date == Fixtures.date(2026, 12, 8, 2, 30))
    }

    @Test func aDayThatTheMonthCannotStartIsCompleteAtOnce() {
        // No day from 30 to 39 exists in February.
        let typed = Self.type("3", into: .day, from: Fixtures.date(2027, 2, 10), .yearMonthDay)

        #expect(typed?.entry == nil)
        #expect(typed?.date == Fixtures.date(2027, 2, 3))
    }

    @Test func waitingDigitsBecomeFinalAsTyped() throws {
        let editing = Self.editing(afternoon, [.yearMonthDay, .hourMinute])
        let year = try #require(Self.type("99", into: .year, from: afternoon, .yearMonthDay)?.entry)
        let zeroHour = try #require(editing.typing("0", into: .hour)?.entry)
        let zeroYear = try #require(editing.typing("0", into: .year)?.entry)
        let limit = Fixtures.date(2026, 12, 10)...Fixtures.date(2026, 12, 20)
        let lateDay = try #require(editing.typing("2", into: .day)?.entry)

        // No century is added, as in the native field.
        #expect(Fixtures.calendar().component(.year, from: editing.date(committing: year)) == 99)
        #expect(editing.date(committing: zeroHour) == afternoon)
        #expect(editing.date(committing: zeroYear) == afternoon)
        #expect(editing.date(committing: lateDay, allowed: limit) == limit.lowerBound)
    }

    @Test func deleteRemovesTheLastDigitAndKeepsTheDateUntilItIsFinal() throws {
        let editing = Self.editing(Fixtures.date(2026, 12, 17, 14, 5), [.yearMonthDay, .hourMinute])
        let one = try #require(editing.deleting(in: .day))
        let none = try #require(editing.deleting(in: .day, after: one))
        let minute = try #require(editing.deleting(in: .minute))

        #expect(one == DateFieldEditing.Entry(field: .day, value: 1, count: 1))
        #expect(editing.text(of: one) == "1")
        #expect(none == DateFieldEditing.Entry(field: .day, value: 0, count: 0))
        #expect(editing.text(of: none).isEmpty)
        #expect(editing.date(committing: none) == Fixtures.date(2026, 12, 17, 14, 5))
        #expect(editing.text(of: minute) == "0")
        #expect(editing.typing("5", into: .day, after: one)?.date == Fixtures.date(2026, 12, 15, 14, 5))
        #expect(editing.deleting(in: .dayPeriod) == nil)
    }

    @Test func waitingDigitsAreShownInTheDigitsOfTheLocale() throws {
        let editing = Self.editing(afternoon, .yearMonthDay, locale: "ar_EG@numbers=arab")
        let entry = try #require(editing.typing("2", into: .year)?.entry)
        let second = try #require(editing.typing("0", into: .year, after: entry)?.entry)

        #expect(editing.text(of: second) == "٢٠")
    }

    @Test func theSixSeparatorCharactersMoveToTheNextSegment() {
        #expect("/-.,: ".allSatisfy(DateFieldEditing.movesToNextSegment))
        #expect(!DateFieldEditing.movesToNextSegment("5") && !DateFieldEditing.movesToNextSegment("a"))
    }

    @Test func theFirstLetterOfAMOrPMSetsTheHalfOfTheDay() {
        let editing = Self.editing(afternoon, [.yearMonthDay, .hourMinute])
        let morning = Fixtures.date(2026, 12, 8, 2, 30)

        #expect(editing.dayPeriod(typing: "a") == morning)
        #expect(editing.dayPeriod(typing: "A") == morning)
        #expect(editing.dayPeriod(typing: "p") == afternoon)
        #expect(editing.dayPeriod(typing: "x") == nil)
        #expect(editing.dayPeriod(typing: "a", allowed: afternoon...afternoon) == nil)
    }

    @Test func theLettersDoNothingWithoutAnAMPMSegmentOrWithOtherSymbols() {
        #expect(Self.editing(afternoon, .yearMonthDay).dayPeriod(typing: "a") == nil)
        // A 24-hour field: the native field moves the hour by 12 here, which the package does not.
        #expect(Self.editing(afternoon, .hourMinute, locale: "de_DE").dayPeriod(typing: "a") == nil)
        // The Japanese symbols do not start with a or p.
        #expect(Self.editing(afternoon, .hourMinute, locale: "ja_JP@hours=h12").dayPeriod(typing: "a") == nil)
    }

    @Test func aLeadingZeroWaitsForTheNextDigit() {
        let zero = Self.type("0", into: .day, from: afternoon, .yearMonthDay)

        #expect(zero?.date == afternoon)
        #expect(Self.type("05", into: .day, from: afternoon, .yearMonthDay)?.date == Fixtures.date(2026, 12, 5, 14, 30))
    }

    @Test func aTwelveHourFieldKeepsTheHalfOfTheDay() {
        #expect(Self.type("9", into: .hour, from: afternoon, .hourMinute)?.date == Fixtures.date(2026, 12, 8, 21, 30))
        #expect(Self.type("12", into: .hour, from: afternoon, .hourMinute)?.date == Fixtures.date(2026, 12, 8, 12, 30))
        #expect(
            Self.type("12", into: .hour, from: Fixtures.date(2026, 12, 8, 9), .hourMinute)?.date
                == Fixtures.date(2026, 12, 8, 0))
    }

    @Test func aTwentyFourHourFieldTakesTheWholeDay() {
        #expect(
            Self.type("21", into: .hour, from: afternoon, .hourMinute, locale: "de_DE")?.date
                == Fixtures.date(2026, 12, 8, 21, 30))
    }

    @Test func aYearTakesFourDigits() {
        let typed = Self.type("2031", into: .year, from: afternoon, .yearMonthDay)

        #expect(typed?.date == Fixtures.date(2031, 12, 8, 14, 30))
        #expect(typed?.entry == nil)
        #expect(Self.type("203", into: .year, from: afternoon, .yearMonthDay)?.entry?.count == 3)
    }

    @Test func arabicIndicDigitsAreDigits() {
        #expect(
            Self.type("٢٥", into: .day, from: afternoon, .yearMonthDay)?.date == Fixtures.date(2026, 12, 25, 14, 30))
    }

    @Test func aLetterOrASegmentWithoutDigitsTypesNothing() {
        let editing = Self.editing(afternoon, [.yearMonthDay, .hourMinute])

        #expect(editing.typing("x", into: .day) == nil)
        #expect(editing.typing("1", into: .dayPeriod) == nil)
    }

    @Test func aTypedDateIsKeptInsideTheAllowedDates() {
        let allowed = Fixtures.date(2026, 12, 5)...Fixtures.date(2026, 12, 20)
        let typed = Self.editing(afternoon, .yearMonthDay).typing("9", into: .month, allowed: allowed)

        #expect(typed?.date == allowed.lowerBound)
    }

    /// Japanese on a twelve-hour clock writes `aK:mm`: its hour counts 0 to 11.
    private static func zeroBasedHour(_ date: Date) -> DateFieldEditing {
        DateFieldEditing(
            DateFieldSegments(
                date: date, elements: .hourMinute, calendar: Fixtures.calendar(), locale: Locale(identifier: "ja_JP"),
                timeZone: .gmt, format: DateFieldFormat(hourCycle: .twelveHour)))
    }

    @Test func aHourThatCountsFromZeroTakesZeroToEleven() throws {
        let editing = Self.zeroBasedHour(afternoon)
        try #require(editing.segments.segments.first { $0.field == .hour }?.symbol == "K")

        #expect(editing.typing("0", into: .hour)?.date == Fixtures.date(2026, 12, 8, 12, 30))
        let one = editing.typing("1", into: .hour)
        #expect(editing.typing("1", into: .hour, after: one?.entry)?.date == Fixtures.date(2026, 12, 8, 23, 30))
        #expect(editing.isValue(DateFieldEditing.Entry(field: .hour, value: 0, count: 1)))
    }

    @Test func aHourThatCountsFromZeroRefusesTwelve() {
        let editing = Self.zeroBasedHour(afternoon)
        let one = editing.typing("1", into: .hour)
        let twelve = editing.typing("2", into: .hour, after: one?.entry)

        #expect(twelve?.date == Fixtures.date(2026, 12, 8, 13, 30))
        #expect(!editing.isValue(DateFieldEditing.Entry(field: .hour, value: 12, count: 2)))
    }

    // MARK: - Moving

    @Test func arrowsMoveBetweenSegmentsAndWrapAtTheEnds() {
        let editing = Self.editing(afternoon, .yearMonthDay)

        #expect(editing.field(from: nil, .right) == .month)
        #expect(editing.field(from: .month, .right) == .day)
        #expect(editing.field(from: .year, .right) == .month)
        #expect(editing.field(from: .month, .left) == .year)
    }

    @Test func arrowsAreMirroredInARightToLeftField() {
        // Arabic reads day, month, year from the right.
        let editing = Self.editing(afternoon, .yearMonthDay, locale: "ar_EG")

        #expect(editing.field(from: nil, .left) == .day)
        #expect(editing.field(from: .day, .left) == .month)
        #expect(editing.field(from: .month, .right) == .day)
    }

    @Test func arrowsFollowThePictureWhenTheViewGivesIt() {
        let editing = Self.editing(afternoon, [.yearMonthDay, .hourMinute], locale: "he_IL")
        // A Hebrew field keeps each number left to right: the time on the left, the date on the right.
        let drawn: [DateFieldSegments.Field] = [.hour, .minute, .day, .month, .year]

        #expect(editing.field(from: .hour, .right, drawn: drawn) == .minute)
        #expect(editing.field(from: .year, .right, drawn: drawn) == .hour)
        #expect(editing.field(from: .hour, .left, drawn: drawn) == .year)
        #expect(editing.field(from: nil, .right, drawn: drawn) == .hour)
    }

    @Test func tabLeavesTheFieldAfterItsLastSegment() {
        let editing = Self.editing(afternoon, .yearMonthDay)

        #expect(editing.field(after: nil) == .month)
        #expect(editing.field(after: .day) == .year)
        #expect(editing.field(after: .year) == nil)
        #expect(editing.field(before: .month) == nil)
        #expect(editing.field(before: nil) == .year)
    }
}
