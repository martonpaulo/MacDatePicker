import Foundation
import Testing

@testable import MacDatePickerKit

@Suite struct DateFieldSegmentsTests {
    private static func field(
        _ date: Date,
        _ elements: DatePickerElements,
        calendar identifier: Calendar.Identifier = .gregorian,
        locale: String = "en_US",
        timeZone: TimeZone = .gmt
    ) -> DateFieldSegments {
        DateFieldSegments(
            date: date,
            elements: elements,
            calendar: Fixtures.calendar(identifier),
            locale: Locale(identifier: locale),
            timeZone: timeZone
        )
    }

    private static func texts(_ field: DateFieldSegments) -> [String] { field.segments.map(\.text) }

    private let afternoon = Fixtures.date(2026, 12, 8, 14, 30, 15)

    // MARK: - Segments

    @Test func anAmericanDateReadsMonthDayYear() {
        let field = Self.field(afternoon, .yearMonthDay)

        #expect(field.fields == [.month, .day, .year])
        #expect(Self.texts(field) == ["12", "/", "8", "/", "2026"])
        #expect(field.isRightToLeft == false)
    }

    @Test func aBritishDateReadsDayMonthYear() {
        let field = Self.field(afternoon, .yearMonthDay, locale: "en_GB")

        #expect(field.fields == [.day, .month, .year])
        #expect(Self.texts(field) == ["08", "/", "12", "/", "2026"])
    }

    @Test func yearAndMonthLeaveOutTheDay() {
        #expect(Self.field(afternoon, .yearMonth).fields == [.month, .year])
    }

    @Test func theEraElementAddsAnEraSegment() {
        let field = Self.field(afternoon, [.yearMonthDay, .era])

        // The American pattern writes the era in its narrow form.
        #expect(field.fields == [.month, .day, .year, .era])
        #expect(field.segments.first { $0.field == .era }?.text == "A")
    }

    @Test func aTwelveHourTimeEndsWithItsDayPeriod() {
        let field = Self.field(afternoon, .hourMinuteSecond)

        #expect(field.fields == [.hour, .minute, .second, .dayPeriod])
        #expect(Self.texts(field) == ["2", ":", "30", ":", "15", "\u{202F}", "PM"])
        #expect(field.usesTwelveHourClock)
    }

    @Test func aTwentyFourHourTimeHasNoDayPeriod() {
        let field = Self.field(afternoon, .hourMinute, locale: "de_DE")

        #expect(field.fields == [.hour, .minute])
        #expect(Self.texts(field) == ["14", ":", "30"])
        #expect(field.usesTwelveHourClock == false)
    }

    @Test func aQuotedLetterIsNotAField() {
        let field = Self.field(afternoon, .hourMinute, locale: "de_DE")
        let clock = Self.field(afternoon, .hourMinute, locale: "fr_CA")

        #expect(field.segments.allSatisfy { $0.field != nil || !$0.text.contains("h") })
        #expect(clock.fields == [.hour, .minute])
        #expect(clock.usesTwelveHourClock == false)
    }

    @Test func aKoreanTimeStartsWithItsDayPeriod() {
        #expect(Self.field(afternoon, .hourMinute, locale: "ko_KR").fields == [.dayPeriod, .hour, .minute])
    }

    @Test func dateAndTimeTogetherKeepTheLocaleOrder() {
        let field = Self.field(afternoon, [.yearMonthDay, .hourMinute])

        #expect(field.fields == [.month, .day, .year, .hour, .minute, .dayPeriod])
    }

    @Test func noElementsMeansNoSegments() {
        #expect(Self.field(afternoon, []).segments.isEmpty)
    }

    @Test func anArabicDateIsRightToLeftWithArabicDigits() {
        let field = Self.field(afternoon, .yearMonthDay, locale: "ar_EG")

        #expect(field.isRightToLeft)
        #expect(field.fields == [.day, .month, .year])
        #expect(field.segments.first?.text == "٨")
    }

    @Test func aHebrewDateIsRightToLeft() {
        let field = Self.field(afternoon, .yearMonthDay, locale: "he_IL")

        #expect(field.isRightToLeft)
        #expect(field.fields == [.day, .month, .year])
    }

    @Test func aJapaneseDateStartsWithItsEra() {
        let field = Self.field(afternoon, .yearMonthDay, calendar: .japanese, locale: "ja_JP")

        #expect(field.fields == [.era, .year, .month, .day])
        #expect(Self.texts(field).joined() == "R8/12/08")
    }

    // MARK: - Stepping

    @Test func theDayWrapsInsideItsMonth() {
        let last = Self.field(Fixtures.date(2026, 12, 31, 14), .yearMonthDay)
        let first = Self.field(Fixtures.date(2026, 12, 1, 14), .yearMonthDay)

        #expect(last.stepped(.day, .up) == Fixtures.date(2026, 12, 1, 14))
        #expect(first.stepped(.day, .down) == Fixtures.date(2026, 12, 31, 14))
    }

    @Test func theMonthWrapsInsideItsYearAndKeepsAValidDay() {
        let december = Self.field(Fixtures.date(2026, 12, 8), .yearMonthDay)
        let january = Self.field(Fixtures.date(2027, 1, 31), .yearMonthDay)

        #expect(december.stepped(.month, .up) == Fixtures.date(2026, 1, 8))
        #expect(january.stepped(.month, .up) == Fixtures.date(2027, 2, 28))
    }

    @Test func theYearMovesWithoutWrapAndStopsAtTheAllowedDates() {
        let leapDay = Self.field(Fixtures.date(2028, 2, 29), .yearMonthDay)
        let allowed = Fixtures.date(2027, 1, 1)...Fixtures.date(2028, 6, 30)

        #expect(leapDay.stepped(.year, .up) == Fixtures.date(2029, 2, 28))
        #expect(leapDay.stepped(.year, .down) == Fixtures.date(2027, 2, 28))
        #expect(leapDay.stepped(.year, .up, allowed: allowed) == allowed.upperBound)
    }

    @Test func aTwelveHourFieldWrapsTheHourInsideItsHalfDay() {
        let field = Self.field(Fixtures.date(2026, 12, 8, 11, 30), .hourMinute)

        #expect(field.stepped(.hour, .up) == Fixtures.date(2026, 12, 8, 0, 30))
        #expect(field.stepped(.dayPeriod, .up) == Fixtures.date(2026, 12, 8, 23, 30))
    }

    @Test func aTwentyFourHourFieldWrapsTheHourInsideItsDay() {
        let field = Self.field(Fixtures.date(2026, 12, 8, 23, 30), .hourMinute, locale: "de_DE")

        #expect(field.stepped(.hour, .up) == Fixtures.date(2026, 12, 8, 0, 30))
        #expect(field.stepped(.hour, .down) == Fixtures.date(2026, 12, 8, 22, 30))
    }

    @Test func theMinuteAndTheSecondWrapWithoutCarrying() {
        let field = Self.field(Fixtures.date(2026, 12, 8, 14, 59, 59), .hourMinuteSecond)

        #expect(field.stepped(.minute, .up) == Fixtures.date(2026, 12, 8, 14, 0, 59))
        #expect(field.stepped(.second, .up) == Fixtures.date(2026, 12, 8, 14, 59, 0))
    }

    @Test func steppingWrapsInsideTheAllowedDates() {
        let allowed = Fixtures.date(2026, 12, 10)...Fixtures.date(2026, 12, 20, 23)
        let field = Self.field(Fixtures.date(2026, 12, 20, 12), .yearMonthDay)

        #expect(field.stepped(.day, .up, allowed: allowed) == Fixtures.date(2026, 12, 10, 12))
        #expect(field.stepped(.month, .up, allowed: allowed) == Fixtures.date(2026, 12, 20, 12))
    }

    @Test func steppingSkipsTheHourThatDaylightSavingRemoves() {
        let early = Fixtures.date(2027, 3, 14, 1, 30, in: Fixtures.newYork)
        let field = Self.field(early, .hourMinute, timeZone: Fixtures.newYork)

        #expect(field.stepped(.hour, .up) == Fixtures.date(2027, 3, 14, 3, 30, in: Fixtures.newYork))
    }

    @Test func aHebrewCommonYearSkipsTheLeapMonth() {
        let common = Self.field(
            Fixtures.month(.hebrew, year: 5786, month: 5), .yearMonthDay, calendar: .hebrew, locale: "he_IL")
        let leap = Self.field(
            Fixtures.month(.hebrew, year: 5787, month: 5), .yearMonthDay, calendar: .hebrew, locale: "he_IL")
        let hebrew = Fixtures.calendar(.hebrew)

        #expect(hebrew.component(.month, from: common.stepped(.month, .up)) == 7)
        #expect(hebrew.component(.month, from: leap.stepped(.month, .up)) == 6)
    }

    @Test func theGregorianEraTogglesAndKeepsTheYear() {
        let field = Self.field(Fixtures.date(2026, 12, 8), [.yearMonthDay, .era])
        let stepped = Fixtures.calendar().dateComponents([.era, .year, .month, .day], from: field.stepped(.era, .up))

        #expect(stepped == DateComponents(era: 0, year: 2026, month: 12, day: 8))
    }
}
