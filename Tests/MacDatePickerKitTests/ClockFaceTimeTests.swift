import Foundation
import Testing

@testable import MacDatePickerKit

/// The times the clock's hands and its AM/PM word give, in GMT, in a zone with daylight saving and
/// in a calendar with eras.
@Suite struct ClockFaceTimeTests {
    private let utc = Fixtures.calendar()
    private let morning = Fixtures.date(2026, 12, 8, 10, 7, 30)

    @Test func theHourHandKeepsTheHalfOfTheDayAndTheMinute() {
        let afternoon = Fixtures.date(2026, 12, 8, 14, 7, 30)

        #expect(
            ClockFace.date(morning, turning: .hour, to: 0.25, calendar: utc) == Fixtures.date(2026, 12, 8, 3, 7, 30))
        #expect(
            ClockFace.date(afternoon, turning: .hour, to: 0.25, calendar: utc) == Fixtures.date(2026, 12, 8, 15, 7, 30))
        #expect(
            ClockFace.date(afternoon, turning: .hour, to: 0.99, calendar: utc) == Fixtures.date(2026, 12, 8, 12, 7, 30))
    }

    @Test func theMinuteHandStopsOnTheInterval() {
        #expect(
            ClockFace.date(morning, turning: .minute, to: 0.3, interval: MinuteInterval(15), calendar: utc)
                == Fixtures.date(2026, 12, 8, 10, 15, 30))
        #expect(
            ClockFace.date(morning, turning: .minute, to: 0.5, calendar: utc) == Fixtures.date(2026, 12, 8, 10, 30, 30))
    }

    @Test func aStepOfTheMinuteHandFollowsTheIntervalAndCarriesIntoTheHour() {
        let late = Fixtures.date(2026, 12, 8, 10, 50)

        #expect(ClockFace.date(late, stepping: .minute, by: 1, calendar: utc) == Fixtures.date(2026, 12, 8, 10, 51))
        #expect(
            ClockFace.date(late, stepping: .minute, by: 1, interval: MinuteInterval(15), calendar: utc)
                == Fixtures.date(2026, 12, 8, 11, 0))
        #expect(
            ClockFace.date(
                Fixtures.date(2026, 12, 8, 11, 0), stepping: .minute, by: -1, interval: MinuteInterval(15),
                calendar: utc)
                == Fixtures.date(2026, 12, 8, 10, 45))
        #expect(ClockFace.date(late, stepping: .hour, by: -1, calendar: utc) == Fixtures.date(2026, 12, 8, 9, 50))
    }

    /// A step of the seconds carries into the minute both ways, as a minute step into the hour (#168).
    @Test func aStepOfTheSecondsCarriesIntoTheMinute() {
        let late = Fixtures.date(2026, 12, 8, 10, 50, 59)

        #expect(ClockFace.date(late, steppingSecondsBy: 1, calendar: utc) == Fixtures.date(2026, 12, 8, 10, 51))
        #expect(
            ClockFace.date(Fixtures.date(2026, 12, 8, 10, 51), steppingSecondsBy: -1, calendar: utc) == late)
    }

    @Test func theOtherHalfOfTheDayKeepsTheWallClockTimeOnTheDayOfAChange() throws {
        try #require(Fixtures.newYork != .gmt, "The zone is missing from the system's time zone data.")
        let newYork = Fixtures.calendar(timeZone: Fixtures.newYork)
        // 00:30 on 8 March 2026, before the clocks move forward at 02:00.
        let early = Fixtures.date(2026, 3, 8, 0, 30, in: Fixtures.newYork)

        #expect(
            ClockFace.dateTogglingDayPeriod(early, calendar: newYork)
                == Fixtures.date(2026, 3, 8, 12, 30, in: Fixtures.newYork))
        #expect(ClockFace.dateTogglingDayPeriod(morning, calendar: utc) == Fixtures.date(2026, 12, 8, 22, 7, 30))
    }

    @Test func aHandTurnedOnADateOfAnEarlierEraKeepsTheEra() throws {
        try #require(Fixtures.tokyo != .gmt, "The zone is missing from the system's time zone data.")
        let japanese = Fixtures.calendar(.japanese, timeZone: Fixtures.tokyo)
        let heisei20 = try #require(
            japanese.date(from: DateComponents(era: 235, year: 20, month: 6, day: 10, hour: 9, minute: 15)))
        let turned = try #require(ClockFace.date(heisei20, turning: .minute, to: 0.5, calendar: japanese))

        #expect(japanese.component(.era, from: turned) == 235)
        #expect(turned == heisei20.addingTimeInterval(15 * 60))
    }

    /// The first letter of the AM or PM symbol sets that half of the day, capital too (#92).
    @Test func theFirstLetterOfASymbolSetsThatHalfOfTheDay() {
        var calendar = Fixtures.calendar()
        calendar.locale = Locale(identifier: "en_US")
        let afternoon = Fixtures.date(2026, 12, 8, 13, 45)
        let morning = Fixtures.date(2026, 12, 8, 1, 45)

        #expect(ClockFace.date(afternoon, typingDayPeriod: "a", calendar: calendar) == morning)
        #expect(ClockFace.date(afternoon, typingDayPeriod: "A", calendar: calendar) == morning)
        #expect(ClockFace.date(morning, typingDayPeriod: "p", calendar: calendar) == afternoon)
        #expect(ClockFace.date(morning, typingDayPeriod: "P", calendar: calendar) == afternoon)
        // The half already set gives the same date; another letter gives none.
        #expect(ClockFace.date(afternoon, typingDayPeriod: "p", calendar: calendar) == afternoon)
        #expect(ClockFace.date(afternoon, typingDayPeriod: "x", calendar: calendar) == nil)
    }

    /// A locale with other symbols uses their own first letters.
    @Test func aLocaleWithOtherSymbolsUsesItsOwnLetters() throws {
        var calendar = Fixtures.calendar()
        calendar.locale = Locale(identifier: "el_GR")
        let afternoon = Fixtures.date(2026, 12, 8, 13, 45)
        let morning = try #require(calendar.amSymbol.first)

        #expect(
            ClockFace.date(afternoon, typingDayPeriod: morning, calendar: calendar) == Fixtures.date(2026, 12, 8, 1, 45)
        )
        #expect(ClockFace.date(afternoon, typingDayPeriod: "a", calendar: calendar) == nil)
    }
}
