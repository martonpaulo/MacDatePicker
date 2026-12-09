import Foundation
import Testing

@testable import MacDatePickerKit

@Suite struct MonthNavigationTests {
    private let gregorian = Fixtures.calendar()

    @Test func withoutAllowedDatesBothNeighboursAreReachable() {
        let navigation = MonthNavigation(displaying: Fixtures.date(2026, 12, 17, 9), calendar: gregorian)

        #expect(navigation.displayed == Fixtures.date(2026, 12, 1))
        #expect(navigation.previous == Fixtures.date(2026, 11, 1))
        #expect(navigation.next == Fixtures.date(2027, 1, 1))
    }

    @Test func aMonthWithNoAllowedDateIsNotReached() {
        let allowed = Fixtures.date(2026, 11, 15)...Fixtures.date(2026, 12, 31, 23, 59, 59)
        let december = MonthNavigation(displaying: Fixtures.date(2026, 12, 1), allowed: allowed, calendar: gregorian)
        let november = MonthNavigation(displaying: Fixtures.date(2026, 11, 20), allowed: allowed, calendar: gregorian)

        #expect(december.previous == Fixtures.date(2026, 11, 1))
        #expect(december.next == nil)
        #expect(november.previous == nil)
        #expect(november.next == Fixtures.date(2026, 12, 1))
    }

    @Test func aMonthWhoseFirstInstantIsAllowedIsReached() {
        let allowed = Fixtures.date(2026, 12, 1)...Fixtures.date(2027, 1, 1)
        let navigation = MonthNavigation(displaying: Fixtures.date(2026, 12, 8), allowed: allowed, calendar: gregorian)

        #expect(navigation.next == Fixtures.date(2027, 1, 1))
    }

    @Test func theShownMonthIsTheDatesOwnOrTheNearestAllowedOne() {
        let allowed = Fixtures.date(2026, 11, 15)...Fixtures.date(2027, 2, 10)

        #expect(
            MonthNavigation.month(showing: Fixtures.date(2026, 12, 8), calendar: gregorian)
                == Fixtures.date(2026, 12, 1))
        #expect(
            MonthNavigation.month(showing: Fixtures.date(2026, 12, 8), allowed: allowed, calendar: gregorian)
                == Fixtures.date(2026, 12, 1))
        #expect(
            MonthNavigation.month(showing: Fixtures.date(2025, 6, 1), allowed: allowed, calendar: gregorian)
                == Fixtures.date(2026, 11, 1))
        #expect(
            MonthNavigation.month(showing: Fixtures.date(2030, 1, 1), allowed: allowed, calendar: gregorian)
                == Fixtures.date(2027, 2, 1))
    }

    // MARK: The visible month (#100)

    @Test func theVisibleMonthReadsTheEraYearAndMonthWithTheCalendar() {
        let components = MonthNavigation.visibleDateComponents(of: Fixtures.date(2026, 12, 17, 9), calendar: gregorian)

        #expect(components.era == 1 && components.year == 2026 && components.month == 12)
        #expect(components.day == nil)
        #expect(components.calendar?.identifier == .gregorian)
    }

    @Test func aNamedMonthIgnoresItsDayAndNeedsAYearAndAMonth() {
        let march = DateComponents(year: 2027, month: 3, day: 31)

        #expect(MonthNavigation.month(named: march, calendar: gregorian) == Fixtures.date(2027, 3, 1))
        #expect(MonthNavigation.month(named: DateComponents(month: 3), calendar: gregorian) == nil)
        #expect(MonthNavigation.month(named: DateComponents(year: 2027), calendar: gregorian) == nil)
    }

    @Test func aNamedMonthOutsideTheAllowedDatesIsTheNearestAllowedMonth() {
        let allowed = Fixtures.date(2026, 12, 10)...Fixtures.date(2027, 2, 10)

        #expect(
            MonthNavigation.month(named: DateComponents(year: 2027, month: 6), allowed: allowed, calendar: gregorian)
                == Fixtures.date(2027, 2, 1))
        #expect(
            MonthNavigation.month(named: DateComponents(year: 2025, month: 1), allowed: allowed, calendar: gregorian)
                == Fixtures.date(2026, 12, 1))
        #expect(
            MonthNavigation.month(named: DateComponents(year: 2027, month: 1), allowed: allowed, calendar: gregorian)
                == Fixtures.date(2027, 1, 1))
    }

    @Test func aMonthOfAnotherCalendarIsConverted() {
        var tevet = DateComponents(year: 5787, month: 4, day: 7)
        tevet.calendar = Fixtures.calendar(.hebrew)

        #expect(MonthNavigation.month(named: tevet, calendar: gregorian) == Fixtures.date(2026, 12, 1))
    }

    /// https://github.com/martonpaulo/MacDatePicker/issues/164
    @Test func aNamedChineseLeapMonthIsThatLeapMonth() {
        // 2025 has a leap sixth month: the sixth month starts on 25 June, the leap one on 25 July.
        let chinese = Fixtures.calendar(.chinese)
        let read = MonthNavigation.visibleDateComponents(of: Fixtures.date(2025, 7, 25), calendar: chinese)
        var leap = DateComponents(era: read.era, year: read.year, month: 6)
        leap.isLeapMonth = true
        var ordinary = leap
        ordinary.isLeapMonth = false

        #expect(MonthNavigation.month(named: leap, calendar: chinese) == Fixtures.date(2025, 7, 25))
        #expect(MonthNavigation.month(named: ordinary, calendar: chinese) == Fixtures.date(2025, 6, 25))
        // The month that was read names itself when it is set back.
        #expect(MonthNavigation.month(named: read, calendar: chinese) == Fixtures.date(2025, 7, 25))
    }

    @Test func aHebrewLeapYearStepsThroughBothAdars() {
        let hebrew = Fixtures.calendar(.hebrew)
        let shevat = Fixtures.month(.hebrew, year: 5787, month: 5)
        let adarI = MonthNavigation(displaying: shevat, calendar: hebrew).next
        let adarII = adarI.flatMap { MonthNavigation(displaying: $0, calendar: hebrew).next }
        let nisan = adarII.flatMap { MonthNavigation(displaying: $0, calendar: hebrew).next }

        #expect(adarI.map { hebrew.component(.month, from: $0) } == 6)
        #expect(adarII.map { hebrew.component(.month, from: $0) } == 7)
        #expect(nisan.map { hebrew.component(.month, from: $0) } == 8)
        #expect(nisan.flatMap { MonthNavigation(displaying: $0, calendar: hebrew).previous } == adarII)
    }

    @Test func aHebrewCommonYearHasOneAdar() {
        let hebrew = Fixtures.calendar(.hebrew)
        let shevat = Fixtures.month(.hebrew, year: 5786, month: 5)
        let adar = MonthNavigation(displaying: shevat, calendar: hebrew).next

        #expect(adar.map { hebrew.component(.month, from: $0) } == 7)
    }

    @Test func theEthiopicYearReachesItsThirteenthMonth() {
        let ethiopic = Fixtures.calendar(.ethiopicAmeteMihret)
        let nehase = Fixtures.month(.ethiopicAmeteMihret, year: 2018, month: 12)
        let pagume = MonthNavigation(displaying: nehase, calendar: ethiopic).next
        let meskerem = pagume.flatMap { MonthNavigation(displaying: $0, calendar: ethiopic).next }

        #expect(
            pagume.map { ethiopic.dateComponents([.year, .month], from: $0) } == DateComponents(year: 2018, month: 13))
        #expect(
            meskerem.map { ethiopic.dateComponents([.year, .month], from: $0) } == DateComponents(year: 2019, month: 1))
    }

    @Test func theJapaneseCalendarCrossesFromHeiseiToReiwa() {
        let japanese = Fixtures.calendar(.japanese)
        let april = MonthNavigation(displaying: Fixtures.date(2019, 4, 15), calendar: japanese)
        let may = april.next.map { MonthNavigation(displaying: $0, calendar: japanese) }
        let heisei = japanese.component(.era, from: april.displayed)

        #expect(april.next == Fixtures.date(2019, 5, 1))
        #expect(may.map { japanese.component(.era, from: $0.displayed) } == heisei + 1)
        #expect(
            may.map { japanese.dateComponents([.year, .month], from: $0.displayed) }
                == DateComponents(year: 1, month: 5))
        #expect(may?.previous == april.displayed)
    }
}
