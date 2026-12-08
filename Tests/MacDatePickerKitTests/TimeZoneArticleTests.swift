import Foundation
import Testing

@testable import MacDatePickerKit

/// The examples of the time zone article (`Sources/MacDatePicker/MacDatePicker.docc/TimeZones.md`),
/// run with the field rules the control draws with. A change here changes the article too.
@Suite struct TimeZoneArticleTests {
    /// The text the field shows for a date, a day with its hour and minute, as the control resolves
    /// it: the calendar, then the `locale` and `timeZone` properties over it.
    private static func shown(_ date: Date, calendar: Calendar, timeZone: TimeZone) -> String {
        DateFieldSegments(
            date: date,
            elements: [.yearMonthDay, .hourMinute],
            calendar: calendar,
            locale: Locale(identifier: "en_GB"),
            timeZone: timeZone
        ).text
    }

    // MARK: - What the value is

    @Test func oneInstantShowsADifferentTimeInEachTimeZone() {
        let meeting = Fixtures.date(2026, 12, 8, 14, 30, in: Fixtures.newYork)

        #expect(Self.shown(meeting, calendar: Fixtures.calendar(), timeZone: Fixtures.newYork) == "08/12/2026, 14:30")
        #expect(Self.shown(meeting, calendar: Fixtures.calendar(), timeZone: Fixtures.tokyo) == "09/12/2026, 04:30")
        #expect(meeting.timeIntervalSince1970 == Fixtures.date(2026, 12, 8, 19, 30).timeIntervalSince1970)
    }

    @Test func theTimeZonePropertyWinsOverTheCalendarsZone() {
        let meeting = Fixtures.date(2026, 12, 8, 14, 30, in: Fixtures.newYork)
        let tokyoCalendar = Fixtures.calendar(timeZone: Fixtures.tokyo)

        #expect(Self.shown(meeting, calendar: tokyoCalendar, timeZone: Fixtures.newYork) == "08/12/2026, 14:30")
    }

    @Test func aStepPastMidnightMovesTheDayOfTheShownZone() {
        let late = Fixtures.date(2026, 12, 8, 23, 0, in: Fixtures.newYork)
        let field = DateFieldSegments(
            date: late, elements: [.yearMonthDay, .hourMinute], calendar: Fixtures.calendar(),
            locale: Locale(identifier: "en_GB"), timeZone: Fixtures.newYork)

        let next = field.stepped(.hour, .up)
        #expect(Self.shown(next, calendar: Fixtures.calendar(), timeZone: Fixtures.newYork) == "09/12/2026, 00:00")
    }

    // MARK: - Mistake 1: reading the printed date

    @Test func aPrintedDateIsInUTCAndAFormatterWithTheZoneReadsThePickedTime() {
        let meeting = Fixtures.date(2026, 12, 8, 14, 30, in: Fixtures.newYork)

        // The hour of `description` follows the Mac's 12-hour or 24-hour clock setting
        // ("19:30:00" or "7:30:00 PM"), so the test reads only the parts no setting changes.
        #expect(meeting.description.hasPrefix("2026-12-08 "))
        #expect(meeting.description.hasSuffix(" +0000"))
        #expect(meeting.ISO8601Format() == "2026-12-08T19:30:00Z")
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = Fixtures.newYork
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        #expect(formatter.string(from: meeting) == "2026-12-08 14:30")
    }

    // MARK: - Mistake 2: a date built in another zone than the shown one

    @Test func aDateBuiltInUTCShowsTheDayBeforeInNewYork() {
        let utcMidnight = Fixtures.date(2026, 12, 8)
        let newYorkMidnight = Fixtures.date(2026, 12, 8, in: Fixtures.newYork)

        #expect(
            Self.shown(utcMidnight, calendar: Fixtures.calendar(), timeZone: Fixtures.newYork) == "07/12/2026, 19:00")
        #expect(
            Self.shown(newYorkMidnight, calendar: Fixtures.calendar(), timeZone: Fixtures.newYork)
                == "08/12/2026, 00:00")
    }

    // MARK: - Mistake 3: a day that moves

    @Test func aDayPickedInTokyoIsTheDayBeforeInNewYork() {
        let pickedInTokyo = Fixtures.date(2026, 3, 15, in: Fixtures.tokyo)

        #expect(Fixtures.calendar(timeZone: Fixtures.newYork).component(.day, from: pickedInTokyo) == 14)
    }

    @Test func aDayKeptInUTCIsTheSameDayEverywhere() {
        let pickedInUTC = Fixtures.date(2026, 3, 15)
        let day = Fixtures.calendar().dateComponents([.year, .month, .day], from: pickedInUTC)

        #expect(day == DateComponents(year: 2026, month: 3, day: 15))
        #expect(
            Self.shown(pickedInUTC, calendar: Fixtures.calendar(timeZone: Fixtures.tokyo), timeZone: .gmt)
                .hasPrefix("15/03/2026"))
        let shownAgain = Fixtures.calendar(timeZone: Fixtures.newYork).date(from: day) ?? .distantPast
        #expect(
            Self.shown(shownAgain, calendar: Fixtures.calendar(), timeZone: Fixtures.newYork).hasPrefix("15/03/2026"))
    }
}
