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

    // The values `UIDatePicker` read back, in docs/research/2026-12-ios-controls-behaviour.md.
    @Test(arguments: [
        ((10, 7, 0), (10, 0, 0)), ((10, 8, 0), (10, 0, 0)), ((10, 52, 0), (10, 45, 0)),
        ((10, 53, 0), (10, 45, 0)), ((23, 59, 0), (23, 45, 0)), ((10, 7, 29), (10, 0, 29)),
    ])
    func roundingGoesDownToAnAllowedMinuteAndKeepsTheSeconds(set: (Int, Int, Int), read: (Int, Int, Int)) {
        let date = Fixtures.date(2026, 12, 17, set.0, set.1, set.2)

        #expect(
            MinuteInterval(15).rounding(date, calendar: calendar)
                == Fixtures.date(2026, 12, 17, read.0, read.1, read.2))
    }

    @Test func roundingClampsFirstAndNeverGoesBelowTheMinimum() {
        let interval = MinuteInterval(30)
        let untilTwentyToEleven = Date.distantPast...Fixtures.date(2026, 12, 17, 10, 40)
        let fromTenPastTen = Fixtures.date(2026, 12, 17, 10, 10)...Date.distantFuture

        #expect(
            interval.rounding(Fixtures.date(2026, 12, 17, 10, 50), allowed: untilTwentyToEleven, calendar: calendar)
                == Fixtures.date(2026, 12, 17, 10, 30))
        #expect(
            interval.rounding(Fixtures.date(2026, 12, 17, 10, 5), allowed: fromTenPastTen, calendar: calendar)
                == Fixtures.date(2026, 12, 17, 10, 10))
    }

    @Test func roundingFollowsTheHourOfTheCalendarsTimeZone() {
        // India is five and a half hours ahead of UTC, so its hours start at half past in UTC.
        let india = TimeZone(identifier: "Asia/Kolkata") ?? .gmt
        let date = Fixtures.date(2026, 12, 8, 14, 52, in: india)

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
