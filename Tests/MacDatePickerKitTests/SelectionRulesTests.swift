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
        #expect(SelectionRules.range(dateValue: low, timeInterval: 0).timeInterval == 0)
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

        #expect(selection == SelectionRules.RangeSelection(dateValue: low, timeInterval: high.timeIntervalSince(low)))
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

        #expect(selection.dateValue == Fixtures.date(2026, 12, 20))
        #expect(selection.dateValue.addingTimeInterval(selection.timeInterval) == high)
    }

    // MARK: - Keeping the time of day

    @Test func aPickedDayTakesTheTimeOfDayOfTheSelection() {
        let selected = Fixtures.date(2026, 12, 8, 14, 30, 15)

        #expect(
            SelectionRules.date(on: Fixtures.date(2026, 12, 20), atTimeOf: selected, calendar: Fixtures.calendar())
                == Fixtures.date(2026, 12, 20, 14, 30, 15))
        #expect(
            SelectionRules.days(
                Fixtures.date(2026, 12, 20)...Fixtures.date(2026, 12, 22), atTimeOf: selected,
                calendar: Fixtures.calendar())
                == Fixtures.date(2026, 12, 20, 14, 30, 15)...Fixtures.date(2026, 12, 22, 14, 30, 15))
    }

    /// The clocks of New York move forward on 8 March 2026 and back on 1 November: a day picked
    /// on either keeps 14:30, and so does the next day.
    @Test(arguments: [(3, 7, 8), (10, 31, 1)])
    func aDayOfADaylightSavingChangeKeepsTheHour(month: Int, before: Int, changeDay: Int) throws {
        try #require(Fixtures.newYork != .gmt, "The zone is missing from the system's time zone data.")
        let calendar = Fixtures.calendar(timeZone: Fixtures.newYork)
        let selected = Fixtures.date(2026, month, before, 14, 30, in: Fixtures.newYork)
        let changeMonth = changeDay < before ? month + 1 : month
        let change = calendar.startOfDay(for: Fixtures.date(2026, changeMonth, changeDay, 12, in: Fixtures.newYork))
        let picked = SelectionRules.date(on: change, atTimeOf: selected, calendar: calendar)
        let next = SelectionRules.date(
            on: calendar.startOfDay(for: picked.addingTimeInterval(86_400)), atTimeOf: picked, calendar: calendar)

        #expect(calendar.dateComponents([.hour, .minute], from: picked) == DateComponents(hour: 14, minute: 30))
        #expect(calendar.dateComponents([.hour, .minute], from: next) == DateComponents(hour: 14, minute: 30))
    }

    @Test func extendingMovesTheEndByDaysAndKeepsTheStart() {
        let calendar = Fixtures.calendar(timeZone: Fixtures.newYork)
        // 8 March 2026 is the day the clocks go forward in New York: a day there has 23 hours.
        let start = Fixtures.date(2026, 3, 6, 14, 30, in: Fixtures.newYork)
        let end = Fixtures.date(2026, 3, 7, 14, 30, in: Fixtures.newYork)

        let longer = SelectionRules.extending(start...end, byDays: 2, calendar: calendar)

        #expect(longer == start...Fixtures.date(2026, 3, 9, 14, 30, in: Fixtures.newYork))
    }

    @Test func extendingRefusesAnEndThatIsNotAllowedOrComesBeforeTheStart() {
        let calendar = Fixtures.calendar()
        let range = low...Fixtures.date(2026, 12, 6, 9)

        #expect(SelectionRules.extending(range, byDays: 30, allowed: low...high, calendar: calendar) == nil)
        #expect(SelectionRules.extending(range, byDays: -7, calendar: calendar) == nil)
        #expect(SelectionRules.extending(range, byDays: -1, calendar: calendar) == low...low)
    }
}
