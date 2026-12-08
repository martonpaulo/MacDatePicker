import Foundation
import Testing

@testable import MacDatePickerKit

@Suite struct MinuteIntervalTests {
    private let calendar = Fixtures.calendar()

    @Test(arguments: [1, 2, 3, 4, 5, 6, 10, 12, 15, 20, 30])
    func aDivisorOfAnHourIsKept(minutes: Int) {
        #expect(MinuteInterval(minutes).minutes == minutes)
    }

    @Test(arguments: [0, -5, 7, 25, 45, 60, 120])
    func anyOtherValueGivesTheDefaultOfOne(minutes: Int) {
        #expect(MinuteInterval(minutes) == .standard)
        #expect(MinuteInterval.standard.minutes == 1)
    }

    @Test func theAllowedMinutesStartAtZero() {
        #expect(MinuteInterval(15).allowedMinutes == [0, 15, 30, 45])
        #expect(MinuteInterval.standard.allowedMinutes.count == 60)
    }

    @Test func roundingGoesToTheNearestAllowedMinuteAndDropsTheSeconds() {
        let interval = MinuteInterval(5)

        #expect(
            interval.rounding(Fixtures.date(2026, 12, 8, 14, 7, 20), calendar: calendar)
                == Fixtures.date(2026, 12, 8, 14, 5))
        #expect(
            interval.rounding(Fixtures.date(2026, 12, 8, 14, 8), calendar: calendar)
                == Fixtures.date(2026, 12, 8, 14, 10))
        #expect(
            interval.rounding(Fixtures.date(2026, 12, 8, 14, 7, 30), calendar: calendar)
                == Fixtures.date(2026, 12, 8, 14, 10))
    }

    @Test func roundingPastTheLastAllowedMinuteReachesTheNextDay() {
        let late = Fixtures.date(2026, 12, 31, 23, 53)

        #expect(MinuteInterval(15).rounding(late, calendar: calendar) == Fixtures.date(2027, 1, 1))
    }

    @Test func roundingFollowsTheHourOfTheCalendarsTimeZone() {
        // India is five and a half hours ahead of UTC, so its hours start at half past in UTC.
        let india = TimeZone(identifier: "Asia/Kolkata") ?? .gmt
        let date = Fixtures.date(2026, 12, 8, 14, 22, in: india)

        #expect(
            MinuteInterval(30).rounding(date, calendar: Fixtures.calendar(timeZone: india))
                == Fixtures.date(2026, 12, 8, 14, 30, in: india))
    }

    @Test func nothingIsRoundedWithTheDefaultOrWithRoundingOff() {
        let date = Fixtures.date(2026, 12, 8, 14, 7, 20)

        #expect(MinuteInterval.standard.rounding(date, calendar: calendar) == date)
        #expect(MinuteInterval(5).rounding(date, rounds: false, calendar: calendar) == date)
    }

    @Test func steppingMovesToTheNextAllowedMinuteAndWraps() {
        let interval = MinuteInterval(5)

        #expect(interval.stepping(10, .up) == 15)
        #expect(interval.stepping(10, .down) == 5)
        #expect(interval.stepping(55, .up) == 0)
        #expect(interval.stepping(0, .down) == 55)
    }

    @Test func steppingFromAMinuteBetweenTwoAllowedOnesStopsAtTheNearerInItsDirection() {
        let interval = MinuteInterval(5)

        #expect(interval.stepping(7, .up) == 10)
        #expect(interval.stepping(7, .down) == 5)
        #expect(interval.stepping(58, .up) == 0)
        #expect(interval.stepping(3, .down) == 0)
    }

    @Test func theDefaultStepsByOneMinute() {
        #expect(MinuteInterval.standard.stepping(59, .up) == 0)
        #expect(MinuteInterval.standard.stepping(30, .down) == 29)
    }

    @Test func aClockHandSnapsToTheNearestAllowedMinute() {
        let interval = MinuteInterval(15)

        #expect(interval.nearest(toMinute: 7.4) == 0)
        #expect(interval.nearest(toMinute: 7.5) == 15)
        #expect(interval.nearest(toMinute: 52.6) == 0)
        #expect(MinuteInterval.standard.nearest(toMinute: 41.6) == 42)
    }
}
