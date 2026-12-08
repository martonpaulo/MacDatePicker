import Foundation
import Testing

@testable import MacDatePickerKit

@Suite struct DayAvailabilityTests {
    private let calendar = Fixtures.calendar()
    private let allowed = Fixtures.date(2026, 12, 5, 15)...Fixtures.date(2026, 12, 24, 9)

    /// Refuses Saturdays and Sundays, by the Gregorian weekday number (1 is Sunday).
    private static let weekdaysOnly: @Sendable (Date) -> Bool = { day in
        ![1, 7].contains(Fixtures.calendar().component(.weekday, from: day))
    }

    @Test func withoutARuleOrARangeEveryDayIsSelectable() {
        let availability = DayAvailability()

        #expect(availability.isSelectable(Fixtures.date(1, 1, 1), calendar: calendar))
        #expect(availability.isSelectable(Fixtures.date(12026, 6, 15), calendar: calendar))
    }

    @Test func theRangeAllowsEveryDayItTouches() {
        let availability = DayAvailability(allowed: allowed)

        #expect(availability.isSelectable(Fixtures.date(2026, 12, 5, 8), calendar: calendar))
        #expect(availability.isSelectable(Fixtures.date(2026, 12, 24, 20), calendar: calendar))
        #expect(availability.isSelectable(Fixtures.date(2026, 12, 4, 23), calendar: calendar) == false)
        #expect(availability.isSelectable(Fixtures.date(2026, 12, 25), calendar: calendar) == false)
    }

    @Test func theRuleRefusesDaysInsideTheRange() {
        let availability = DayAvailability(allowed: allowed, canSelect: Self.weekdaysOnly)

        // 12 December 2026 is a Saturday.
        #expect(availability.isSelectable(Fixtures.date(2026, 12, 12, 10), calendar: calendar) == false)
        #expect(availability.isSelectable(Fixtures.date(2026, 12, 11, 10), calendar: calendar))
    }

    @Test func theRuleIsAskedWithTheFirstInstantOfTheDay() {
        let availability = DayAvailability { $0 == Fixtures.date(2026, 12, 8) }

        #expect(availability.isSelectable(Fixtures.date(2026, 12, 8, 17, 45), calendar: calendar))
    }

    @Test func anArrowSkipsRefusedDaysAndKeepsTheTimeOfDay() {
        let availability = DayAvailability(canSelect: Self.weekdaysOnly)
        let friday = Fixtures.date(2026, 12, 11, 15, 30)

        #expect(availability.moving(friday, .dayForward, calendar: calendar) == Fixtures.date(2026, 12, 14, 15, 30))
        #expect(
            availability.moving(Fixtures.date(2026, 12, 14, 15, 30), .dayBackward, calendar: calendar) == friday)
        #expect(availability.moving(friday, .weekForward, calendar: calendar) == Fixtures.date(2026, 12, 18, 15, 30))
    }

    @Test func aWeekMoveOntoARefusedDayGoesOnByWeeks() {
        let availability = DayAvailability { $0 != Fixtures.date(2026, 12, 15) }

        #expect(
            availability.moving(Fixtures.date(2026, 12, 8, 9), .weekForward, calendar: calendar)
                == Fixtures.date(2026, 12, 22, 9))
    }

    @Test func anArrowStopsAtTheEndOfTheRange() {
        let availability = DayAvailability(allowed: allowed, canSelect: Self.weekdaysOnly)

        #expect(availability.moving(Fixtures.date(2026, 12, 24, 9), .dayForward, calendar: calendar) == nil)
        #expect(availability.moving(Fixtures.date(2026, 12, 20, 9), .weekForward, calendar: calendar) == nil)
        // The 5th is a Saturday, so nothing before the 7th is selectable.
        #expect(availability.moving(Fixtures.date(2026, 12, 7, 9), .dayBackward, calendar: calendar) == nil)
    }

    @Test func aRuleThatRefusesEverythingEndsTheSearch() {
        let availability = DayAvailability { _ in false }

        #expect(availability.moving(Fixtures.date(2026, 12, 8), .dayForward, calendar: calendar) == nil)
    }

    /// `minDate` on 8 December at 14:00 and a selection on the 9th at 09:00: the arrow reaches the
    /// 8th at `minDate`'s time, with or without a rule for single days.
    @Test func anArrowReachesTheDayOfMinDateAtItsTime() {
        let minDate = Fixtures.date(2026, 12, 8, 14)
        let allowed = minDate...Date.distantFuture
        let nine = Fixtures.date(2026, 12, 9, 9)

        #expect(DayAvailability(allowed: allowed).moving(nine, .dayBackward, calendar: calendar) == minDate)
        #expect(
            DayAvailability(allowed: allowed, canSelect: { _ in true }).moving(nine, .dayBackward, calendar: calendar)
                == minDate)
    }
}
