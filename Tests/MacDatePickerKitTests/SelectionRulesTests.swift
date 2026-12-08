import Foundation
import Testing

@testable import MacDatePickerKit

@Suite struct SelectionRulesTests {
    private let low = Fixtures.date(2026, 12, 5, 9)
    private let high = Fixtures.date(2026, 12, 24, 9)

    @Test func theAllowedDatesFollowMinDateAndMaxDate() {
        #expect(SelectionRules.allowedDates(minDate: nil, maxDate: nil) == nil)
        #expect(SelectionRules.allowedDates(minDate: low, maxDate: high) == low...high)
        #expect(SelectionRules.allowedDates(minDate: low, maxDate: nil) == low...Date.distantFuture)
        #expect(SelectionRules.allowedDates(minDate: nil, maxDate: high) == Date.distantPast...high)
    }

    @Test func aMinDateLaterThanMaxDateWins() {
        #expect(SelectionRules.allowedDates(minDate: high, maxDate: low) == high...high)
    }

    @Test func clampingMovesADateToTheNearestAllowedInstant() {
        let inside = Fixtures.date(2026, 12, 8, 14)

        #expect(SelectionRules.clamp(inside, to: low...high) == inside)
        #expect(SelectionRules.clamp(Fixtures.date(2026, 1, 1), to: low...high) == low)
        #expect(SelectionRules.clamp(Fixtures.date(2027, 1, 1), to: low...high) == high)
        #expect(SelectionRules.clamp(inside, to: nil) == inside)
        #expect(SelectionRules.clamp(low, to: low...high) == low)
    }

    @Test func aStartAndATimeIntervalDescribeTheRange() {
        let selection = SelectionRules.range(dateValue: low, timeInterval: 3600)

        #expect(selection.dateValue == low)
        #expect(selection.timeInterval == 3600)
        #expect(selection.range == low...low.addingTimeInterval(3600))
        #expect(SelectionRules.range(dateValue: low, timeInterval: 0).range == low...low)
    }

    @Test func aNegativeIntervalRunsForwardFromItsEarlierEnd() {
        let selection = SelectionRules.range(dateValue: high, timeInterval: -3600)

        #expect(selection.dateValue == high.addingTimeInterval(-3600))
        #expect(selection.timeInterval == 3600)
    }

    @Test func bothEndsOfARangeStayInsideTheAllowedDates() {
        let selection = SelectionRules.range(
            dateValue: Fixtures.date(2026, 12, 1),
            timeInterval: 40 * 86_400,
            allowed: low...high
        )

        #expect(selection.range == low...high)
    }

    @Test func extendingADateSelectsWholeDaysInEitherDirection() {
        let calendar = Fixtures.calendar()
        let forward = SelectionRules.extend(
            from: Fixtures.date(2026, 12, 3, 15), to: Fixtures.date(2026, 12, 5, 8), calendar: calendar)
        let backward = SelectionRules.extend(
            from: Fixtures.date(2026, 12, 5, 8), to: Fixtures.date(2026, 12, 3, 15), calendar: calendar)
        let sameDay = SelectionRules.extend(
            from: Fixtures.date(2026, 12, 3, 15), to: Fixtures.date(2026, 12, 3, 9), calendar: calendar)

        #expect(
            forward == SelectionRules.RangeSelection(dateValue: Fixtures.date(2026, 12, 3), timeInterval: 2 * 86_400))
        #expect(backward == forward)
        #expect(sameDay.timeInterval == 0)
    }

    @Test func extendingAcrossADaylightSavingChangeCountsRealSeconds() {
        let calendar = Fixtures.calendar(timeZone: Fixtures.newYork)
        let selection = SelectionRules.extend(
            from: Fixtures.date(2027, 3, 13, 12, in: Fixtures.newYork),
            to: Fixtures.date(2027, 3, 15, 12, in: Fixtures.newYork),
            calendar: calendar
        )

        #expect(selection.dateValue == Fixtures.date(2027, 3, 13, in: Fixtures.newYork))
        #expect(selection.timeInterval == 47 * 3600)
    }

    @Test func extendingBeyondTheAllowedDatesStopsAtTheirEnd() {
        let selection = SelectionRules.extend(
            from: Fixtures.date(2026, 12, 20),
            to: Fixtures.date(2026, 12, 30),
            allowed: low...high,
            calendar: Fixtures.calendar()
        )

        #expect(selection.range == Fixtures.date(2026, 12, 20)...high)
    }
}
