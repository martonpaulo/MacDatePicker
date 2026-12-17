import Foundation
import Testing

@testable import MacDatePickerKit

/// The display format of the field: what an app chooses beyond the locale's own layout. The
/// instant is Tuesday 8 December 2026, 14:30:15 UTC.
@Suite struct DateFieldFormatTests {
    private let afternoon = Fixtures.date(2026, 12, 8, 14, 30, 15)

    private func field(
        _ format: DateFieldFormat, _ elements: DatePickerElements = .yearMonthDay, locale: String = "en_US",
        date: Date? = nil
    ) -> DateFieldSegments {
        DateFieldSegments(
            date: date ?? afternoon, elements: elements, calendar: Fixtures.calendar(),
            locale: Locale(identifier: locale), timeZone: .gmt, format: format)
    }

    private func text(_ field: DateFieldSegments) -> String { field.segments.map(\.text).joined() }

    @Test func withoutAChoiceTheFieldIsTheNativeOne() {
        let elements: DatePickerElements = [.yearMonthDay, .hourMinuteSecond]
        let native = DateFieldSegments(
            date: afternoon, elements: elements, calendar: Fixtures.calendar(), locale: Locale(identifier: "en_US"),
            timeZone: .gmt)

        #expect(DateFieldFormat() == .native)
        #expect(field(.native, elements) == native)
        #expect(!native.fields.contains(.weekday))
    }

    @Test func leadingZerosAreAddedOrRemovedAndTheMinutesKeepTheirs() {
        #expect(text(field(DateFieldFormat(leadingZeros: true))) == "12/08/2026")
        #expect(text(field(DateFieldFormat(leadingZeros: false), locale: "en_GB")) == "8/12/2026")

        let early = Fixtures.date(2026, 12, 8, 2, 5, 9)
        let padded = field(DateFieldFormat(leadingZeros: true), .hourMinuteSecond, date: early)
        let plain = field(DateFieldFormat(leadingZeros: false), .hourMinuteSecond, locale: "en_GB", date: early)
        #expect(padded.segments.first?.text == "02")
        #expect(plain.segments.prefix(5).map(\.text) == ["2", ":", "05", ":", "09"])
    }

    /// With nothing chosen the day and the month have two digits, also where the locale writes one,
    /// so a date fills the field, and the hour keeps the locale's own (#188).
    @Test func byDefaultTheDayAndTheMonthHaveTwoDigitsAndTheHourKeepsTheLocales() {
        let early = Fixtures.date(2027, 1, 8, 5, 0, 0)

        #expect(
            field(.native, [.yearMonthDay, .hourMinute], date: early).segments.prefix(7).map(\.text) == [
                "01", "/", "08", "/", "2027", ", ", "5",
            ])
        #expect(text(field(.native, locale: "es_ES", date: early)) == "08/01/2027")
    }

    @Test func aMonthWrittenAsANameKeepsItsName() {
        // The Hebrew calendar writes its months as names in English.
        let named = DateFieldSegments(
            date: afternoon, elements: .yearMonthDay, calendar: Fixtures.calendar(.hebrew),
            locale: Locale(identifier: "en_US"), timeZone: .gmt, format: DateFieldFormat(leadingZeros: true))

        #expect(named.segments.first { $0.field == .month }?.text == "Kislev")
    }

    @Test func theWeekdayIsASegmentOfItsOwnInTheLocalesPlace() {
        let short = field(DateFieldFormat(weekday: .abbreviated))
        let long = field(DateFieldFormat(weekday: .wide))

        #expect(text(short) == "Tue, 12/08/2026")
        #expect(text(long) == "Tuesday, 12/08/2026")
        #expect(short.fields == [.weekday, .month, .day, .year])
        #expect(short.possibleTexts(of: .weekday) == ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"])
        #expect(text(field(DateFieldFormat(weekday: .wide), locale: "pt_BR")).hasPrefix("terça-feira"))
        // A date without its day has no weekday.
        #expect(!field(DateFieldFormat(weekday: .wide), .yearMonth).fields.contains(.weekday))
    }

    @Test func aStepOnTheWeekdayMovesTheDayAndTakesNoDigit() {
        let end = Fixtures.date(2026, 12, 31, 14, 30, 15)
        let segments = field(DateFieldFormat(weekday: .abbreviated), date: end)
        let editing = DateFieldEditing(segments)

        #expect(segments.stepped(.weekday, .up) == Fixtures.date(2027, 1, 1, 14, 30, 15))
        #expect(segments.stepped(.weekday, .down) == Fixtures.date(2026, 12, 30, 14, 30, 15))
        #expect(segments.stepped(.weekday, .up, allowed: end...end) == end)
        #expect(editing.typing("3", into: .weekday) == nil)
        #expect(editing.deleting(in: .weekday) == nil)
    }

    @Test func theHourCycleOverridesTheLocale() {
        let military = field(DateFieldFormat(hourCycle: .twentyFourHour), .hourMinute)
        let german = field(DateFieldFormat(hourCycle: .twelveHour), .hourMinute, locale: "de_DE")

        #expect(text(military) == "14:30")
        #expect(military.fields == [.hour, .minute] && !military.usesTwelveHourClock)
        #expect(german.usesTwelveHourClock && german.fields.contains(.dayPeriod))
        #expect(german.segments.first { $0.field == .hour }?.text == "2")
        #expect(DateFieldEditing(military).typing("2", into: .hour)?.entry != nil)
    }

    @Test func theYearAloneIsOneSegmentAndStepsAsAYear() {
        let year = field(DateFieldFormat(showsYearAlone: true))
        let withTime = field(DateFieldFormat(showsYearAlone: true), [.yearMonthDay, .hourMinute])

        #expect(text(year) == "2026" && year.fields == [.year])
        #expect(year.stepped(.year, .up) == Fixtures.date(2027, 12, 8, 14, 30, 15))
        #expect(withTime.fields == [.year, .hour, .minute, .dayPeriod])
        // A time alone has no year to show.
        #expect(field(DateFieldFormat(showsYearAlone: true), .hourMinute).fields == [.hour, .minute, .dayPeriod])
    }

    @Test func steppingAndTypingMeanTheSameWithLeadingZeros() {
        let segments = field(DateFieldFormat(leadingZeros: true), date: Fixtures.date(2026, 12, 31, 14, 30, 15))
        let editing = DateFieldEditing(segments)

        #expect(segments.stepped(.day, .up) == Fixtures.date(2027, 1, 1, 14, 30, 15))
        #expect(editing.typing("5", into: .day)?.date == Fixtures.date(2026, 12, 5, 14, 30, 15))
        #expect(editing.deleting(in: .day) == DateFieldEditing.Entry(field: .day, value: 3, count: 1))
    }
}
