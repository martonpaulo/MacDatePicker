import Foundation
import Testing

@testable import MacDatePickerKit

/// The text Copy gives and the date a pasted text gives. The field's instant is Tuesday
/// 8 December 2026, 14:30:15 UTC.
@Suite struct DateFieldPasteTests {
    private let afternoon = Fixtures.date(2026, 12, 8, 14, 30, 15)

    private func field(
        _ elements: DatePickerElements, locale: String = "en_US", format: DateFieldFormat = .native, date: Date? = nil
    ) -> DateFieldSegments {
        DateFieldSegments(
            date: date ?? afternoon, elements: elements, calendar: Fixtures.calendar(),
            locale: Locale(identifier: locale), timeZone: .gmt, format: format)
    }

    @Test func theCopiedTextIsReadBackAsTheSameDate() {
        let formats = [
            DateFieldFormat.native, DateFieldFormat(leadingZeros: true, weekday: .wide, hourCycle: .twentyFourHour),
        ]
        for locale in ["en_US", "en_GB", "de_DE", "pt_BR", "ja_JP"] {
            for format in formats {
                let field = field([.yearMonthDay, .hourMinuteSecond], locale: locale, format: format)
                let other = self.field(
                    [.yearMonthDay, .hourMinuteSecond], locale: locale, format: format,
                    date: Fixtures.date(2031, 2, 3, 4, 5, 6))

                #expect(other.date(pasting: field.text) == afternoon, "\(locale): \(field.text)")
            }
        }
    }

    @Test func onlyThePartsTheFieldShowsChange() {
        let dateOnly = field(.yearMonthDay)
        let timeOnly = field(.hourMinute)

        #expect(dateOnly.text == "12/08/2026")
        #expect(dateOnly.date(pasting: "3/9/2030") == Fixtures.date(2030, 3, 9, 14, 30, 15))
        #expect(dateOnly.date(pasting: "  3/9/2030\n") == Fixtures.date(2030, 3, 9, 14, 30, 15))
        #expect(timeOnly.date(pasting: "9:05\u{202F}AM") == Fixtures.date(2026, 12, 8, 9, 5, 15))
    }

    @Test func iso8601IsReadAsADateOrAsAnInstant() {
        let whole = field([.yearMonthDay, .hourMinuteSecond])
        let dateOnly = field(.yearMonthDay)

        #expect(whole.date(pasting: "2030-03-09") == Fixtures.date(2030, 3, 9, 14, 30, 15))
        #expect(whole.date(pasting: "2030-03-09T07:08:09Z") == Fixtures.date(2030, 3, 9, 7, 8, 9))
        #expect(whole.date(pasting: "2030-03-09T07:08:09.250Z") == Fixtures.date(2030, 3, 9, 7, 8, 9))
        // 23:30 in New York is already the next day in the field's own time zone.
        #expect(whole.date(pasting: "2030-03-09T23:30:00-05:00") == Fixtures.date(2030, 3, 10, 4, 30, 0))
        #expect(dateOnly.date(pasting: "2030-03-09T07:08:09Z") == Fixtures.date(2030, 3, 9, 14, 30, 15))
        // A time has no date to take from the text.
        #expect(field(.hourMinute).date(pasting: "2030-03-09") == afternoon)
    }

    @Test func aMonthAndAYearKeepTheDayOrTakeTheMonthsLast() {
        let end = field(.yearMonth, date: Fixtures.date(2026, 12, 31, 14, 30, 15))

        #expect(end.text == "12/2026")
        #expect(end.date(pasting: "2/2027") == Fixtures.date(2027, 2, 28, 14, 30, 15))
        #expect(end.date(pasting: "2028-02-10") == Fixtures.date(2028, 2, 29, 14, 30, 15))
    }

    @Test(arguments: ["", "   ", "tomorrow", "12/8", "2030-13-45", "hello 12/8/2026 world", "99/99/9999"])
    func aTextThatIsNoDateGivesNothing(text: String) {
        #expect(field([.yearMonthDay, .hourMinuteSecond]).date(pasting: text) == nil)
        #expect(field(.yearMonthDay).date(pasting: text) == nil)
    }

    @Test func aFieldWithNoSegmentReadsNothing() {
        #expect(field([]).date(pasting: "2030-03-09") == nil)
    }
}
