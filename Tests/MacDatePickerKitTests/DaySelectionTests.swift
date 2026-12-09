import Foundation
import Testing

@testable import MacDatePickerKit

@Suite struct DaySelectionTests {
    private let calendar = Fixtures.calendar()

    // MARK: - Several days

    @Test func aPressAddsADayAndASecondPressRemovesIt() {
        var selection = DaySelection.Days()

        selection.toggle(Fixtures.date(2026, 12, 8, 9), calendar: calendar)
        selection.toggle(Fixtures.date(2026, 12, 24, 18), calendar: calendar)
        #expect(
            selection.days == [
                DateComponents(era: 1, year: 2026, month: 12, day: 8),
                DateComponents(era: 1, year: 2026, month: 12, day: 24),
            ])

        selection.toggle(Fixtures.date(2026, 12, 8, 23), calendar: calendar)
        #expect(selection.days == [DateComponents(era: 1, year: 2026, month: 12, day: 24)])
    }

    /// https://github.com/martonpaulo/MacDatePicker/issues/19
    @Test func givenDaysAreKeptInOneFormWhateverTheirOtherParts() {
        let noon = Fixtures.date(2026, 12, 8, 12)
        var read = calendar.dateComponents([.era, .year, .month, .day], from: noon)
        read.isLeapMonth = false
        let written = DateComponents(year: 2026, month: 12, day: 8, hour: 9)

        for given in [read, written] {
            let selection = DaySelection.Days([given], calendar: calendar)
            #expect(selection.days == [DateComponents(era: 1, year: 2026, month: 12, day: 8)])
            #expect(selection.contains(noon, calendar: calendar))
        }
        #expect(DaySelection.Days([read, written], calendar: calendar).days.count == 1)
    }

    @Test func aPlainPickKeepsOnlyThatDayAndCommandAddsOrRemoves() {
        var selection = DaySelection.Days()
        selection.pick(Fixtures.date(2026, 12, 8), .toggle, calendar: calendar)
        selection.pick(Fixtures.date(2026, 12, 24), .toggle, calendar: calendar)
        #expect(selection.days.count == 2)

        selection.pick(Fixtures.date(2026, 12, 24), .toggle, calendar: calendar)
        #expect(selection.days == [DateComponents(era: 1, year: 2026, month: 12, day: 8)])

        selection.pick(Fixtures.date(2026, 12, 3, 9), .toggle, calendar: calendar)
        selection.pick(Fixtures.date(2026, 12, 20, 9), .only, calendar: calendar)
        #expect(selection.days == [DateComponents(era: 1, year: 2026, month: 12, day: 20)])
    }

    @Test func shiftExtendsFromASelectedAnchorInEitherDirectionAndSkipsRefusedDays() {
        let anchor = Fixtures.date(2026, 12, 30, 15)
        var selection = DaySelection.Days()
        // The anchor is not selected: only the day itself is picked.
        selection.pick(Fixtures.date(2026, 12, 28), .extend, from: anchor, calendar: calendar)
        #expect(selection.days.compactMap(\.day) == [28])

        selection.pick(anchor, .toggle, calendar: calendar)
        selection.pick(Fixtures.date(2027, 1, 2, 8), .extend, from: anchor, calendar: calendar) {
            $0 != Fixtures.date(2026, 12, 31)
        }
        #expect(selection.days.compactMap(\.day).sorted() == [1, 2, 28, 30])

        selection.pick(Fixtures.date(2026, 12, 27), .extend, from: anchor, calendar: calendar)
        #expect(selection.days.compactMap(\.day).sorted() == [1, 2, 27, 28, 29, 30])
    }

    @Test func oneExtensionAddsAtMostAYearOfDays() {
        let anchor = Fixtures.date(2020, 1, 1)
        var selection = DaySelection.Days()
        selection.pick(anchor, .only, calendar: calendar)
        selection.pick(Fixtures.date(2026, 12, 8), .extend, from: anchor, calendar: calendar)

        #expect(selection.days.count == DaySelection.Days.longestExtension + 1)
    }

    @Test func aDayIsSelectedAtEveryInstantOfIt() {
        let selection = DaySelection.Days([DateComponents(era: 1, year: 2026, month: 12, day: 8)], calendar: calendar)

        #expect(selection.contains(Fixtures.date(2026, 12, 8), calendar: calendar))
        #expect(selection.contains(Fixtures.date(2026, 12, 8, 23, 59, 59), calendar: calendar))
        #expect(selection.contains(Fixtures.date(2026, 12, 9), calendar: calendar) == false)
    }

    @Test func theDayFollowsTheCalendarsTimeZone() {
        // 20:00 in New York on the 8th is already the 9th in Tokyo.
        let instant = Fixtures.date(2026, 12, 8, 20, in: Fixtures.newYork)
        var selection = DaySelection.Days()
        selection.toggle(instant, calendar: Fixtures.calendar(timeZone: Fixtures.tokyo))

        #expect(selection.days == [DateComponents(era: 1, year: 2026, month: 12, day: 9)])
    }

    @Test func aChineseLeapMonthIsADifferentDayFromItsOrdinaryMonth() {
        // 2025 has a leap sixth month: the 1st of the sixth month is 25 June, of the leap one 25 July.
        let chinese = Fixtures.calendar(.chinese)
        var selection = DaySelection.Days()
        selection.toggle(Fixtures.date(2025, 6, 25), calendar: chinese)
        selection.toggle(Fixtures.date(2025, 7, 25), calendar: chinese)

        #expect(selection.days.count == 2)
        #expect(selection.days.filter { $0.isLeapMonth == true }.map(\.month) == [6])
        #expect(selection.days.allSatisfy { $0.month == 6 && $0.day == 1 })
    }

    // MARK: - A week

    @Test func anAmericanWeekStartsOnSundayAndBelongsToTheYearOfItsSaturday() {
        // 1 January 2027 is a Friday; the American week 1 of 2027 holds it.
        var american = calendar
        american.firstWeekday = 1
        american.minimumDaysInFirstWeek = 1
        let week = DaySelection.Week(containing: Fixtures.date(2026, 12, 29, 15), calendar: american)

        #expect(week == DaySelection.Week(weekOfYear: 1, yearForWeekOfYear: 2027))
        #expect(
            week.days(calendar: american) == (27...31).map { Fixtures.date(2026, 12, $0) }
                + [1, 2].map { Fixtures.date(2027, 1, $0) })
    }

    @Test func anISOWeekStartsOnMondayAndCanBeTheFiftyThirdWeek() {
        // 2026 starts on a Thursday, so it has an ISO week 53, from 28 December to 3 January.
        let iso = Calendar(identifier: .iso8601)
        var utc = iso
        utc.timeZone = .gmt
        let week = DaySelection.Week(containing: Fixtures.date(2027, 1, 2), calendar: utc)

        #expect(week == DaySelection.Week(weekOfYear: 53, yearForWeekOfYear: 2026))
        #expect(week.range(calendar: utc) == Fixtures.date(2026, 12, 28)...Fixtures.date(2027, 1, 3))
    }

    @Test func everyDayOfAWeekSelectsTheSameWeek() {
        let iso = Calendar(identifier: .iso8601)
        var utc = iso
        utc.timeZone = .gmt
        let weeks = Set((7...13).map { DaySelection.Week(containing: Fixtures.date(2026, 12, $0, 12), calendar: utc) })

        #expect(weeks == [DaySelection.Week(weekOfYear: 50, yearForWeekOfYear: 2026)])
    }

    /// https://github.com/martonpaulo/MacDatePicker/issues/165
    @Test func aJapaneseWeekOfAnEarlierEraHoldsItsOwnDays() {
        // 13 June 2018 is a Wednesday of Heisei 30; the era of today is Reiwa.
        var japanese = Fixtures.calendar(.japanese)
        japanese.firstWeekday = 1
        let heisei = DaySelection.Week(containing: Fixtures.date(2018, 6, 13, 15), calendar: japanese)
        // 13 June 2048 is Reiwa 30, the year a week of Heisei 30 would become with the era lost.
        let reiwa = DaySelection.Week(containing: Fixtures.date(2048, 6, 13, 15), calendar: japanese)

        // The year for the week of the year counts across the eras, so the week needs no era.
        #expect(japanese.component(.year, from: Fixtures.date(2018, 6, 13)) == 30)
        #expect(heisei.yearForWeekOfYear == 2018)
        #expect(heisei.days(calendar: japanese) == (10...16).map { Fixtures.date(2018, 6, $0) })
        #expect(heisei.range(calendar: japanese) == Fixtures.date(2018, 6, 10)...Fixtures.date(2018, 6, 16))
        #expect(reiwa.days(calendar: japanese) == (7...13).map { Fixtures.date(2048, 6, $0) })
        #expect(heisei != reiwa)
    }

}
