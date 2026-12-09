import Foundation
import Testing

@testable import MacDatePickerKit

@Suite struct MonthGridTests {
    private static func calendar(_ identifier: Calendar.Identifier = .gregorian, locale: String) -> Calendar {
        var calendar = Calendar(identifier: identifier)
        calendar.timeZone = .gmt
        calendar.locale = Locale(identifier: locale)
        return calendar
    }

    private static func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        let components = DateComponents(year: year, month: month, day: day, hour: hour)
        return calendar(locale: "en_GB").date(from: components) ?? .distantPast
    }

    private static func grid(
        _ month: Date,
        selection: ClosedRange<Date>? = nil,
        allowed: ClosedRange<Date>? = nil,
        calendar identifier: Calendar.Identifier = .gregorian,
        locale: String = "en_GB"
    ) -> MonthGrid {
        MonthGrid(
            displaying: month,
            selection: selection,
            today: date(2026, 12, 8),
            allowed: allowed,
            calendar: calendar(identifier, locale: locale),
            locale: Locale(identifier: locale)
        )
    }

    private static func labels(_ days: some Sequence<MonthGrid.Day>) -> [String] { days.map(\.label) }

    @Test func aMondayFirstMonthStartsWithTheDaysOfTheMonthBefore() {
        let day17 = Self.date(2026, 12, 17)
        let grid = Self.grid(day17, selection: day17...day17)

        #expect(grid.days.count == MonthGrid.dayCount)
        #expect(grid.title == "December 2026")
        #expect(grid.weekdaySymbols == ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"])
        #expect(Self.labels(grid.days.prefix(3)) == ["30", "1", "2"])
        #expect(grid.days[0].isInDisplayedMonth == false)
        #expect(Self.labels(grid.days.suffix(2)) == ["9", "10"])
        #expect(Self.labels(grid.days.filter(\.isToday)) == ["8"])
        #expect(grid.days.filter { $0.rangePosition == .single }.map(\.label) == ["17"])
    }

    @Test func aSundayFirstLocaleStartsTheWeekOnSunday() {
        let grid = Self.grid(Self.date(2026, 12, 17), locale: "en_US")

        #expect(grid.weekdaySymbols.first == "Su")
        #expect(Self.labels(grid.days.prefix(3)) == ["29", "30", "1"])
    }

    @Test func aMonthThatStartsOnSaturdayNeedsTheSixthWeek() {
        let grid = Self.grid(Self.date(2026, 8, 31))

        #expect(grid.days[35].label == "31")
        #expect(grid.days[35].isInDisplayedMonth)
        #expect(grid.days[36].isInDisplayedMonth == false)
    }

    @Test func aMonthOfExactlyFourWeeksKeepsSixWeeks() {
        let grid = Self.grid(Self.date(2027, 2, 14))

        #expect(grid.days.count == MonthGrid.dayCount)
        #expect(grid.days.filter(\.isInDisplayedMonth).count == 28)
        #expect(grid.days[0].label == "1")
        #expect(Self.labels(grid.days.suffix(1)) == ["14"])
    }

    @Test func aLeapYearHasTheTwentyNinthOfFebruary() {
        let grid = Self.grid(Self.date(2028, 2, 29))

        #expect(grid.days.filter(\.isInDisplayedMonth).last?.label == "29")
    }

    @Test func aRangeAcrossTwoMonthsMarksItsEndsAndItsMiddle() {
        let grid = Self.grid(Self.date(2026, 12, 28), selection: Self.date(2026, 12, 28)...Self.date(2027, 1, 3))
        let selected = grid.days.filter { $0.rangePosition != nil }

        #expect(Self.labels(selected) == ["28", "29", "30", "31", "1", "2", "3"])
        #expect(selected.first?.rangePosition == .start)
        #expect(selected.last?.rangePosition == .end)
        #expect(selected.dropFirst().dropLast().allSatisfy { $0.rangePosition == .middle })
    }

    @Test func daysOutsideTheAllowedDatesAreNotSelectable() {
        let allowed = Self.date(2026, 12, 5, hour: 9)...Self.date(2026, 12, 24, hour: 9)
        let grid = Self.grid(Self.date(2026, 12, 17), allowed: allowed)
        let selectable = grid.days.filter(\.isSelectable)

        #expect(selectable.first?.label == "5")
        #expect(selectable.last?.label == "24")
        #expect(selectable.count == 20)
    }

    @Test func theHebrewCalendarInHebrewUsesHebrewNumeralsAndItsLeapMonth() {
        let adarI = Self.date(2027, 2, 20)
        let grid = Self.grid(adarI, calendar: .hebrew, locale: "he_IL")

        #expect(grid.title.contains("אדר א׳"))
        #expect(grid.days.first(where: \.isInDisplayedMonth)?.label == "א׳")
        #expect(grid.days.filter(\.isInDisplayedMonth).count == 30)
    }

    @Test func thePersianCalendarUsesPersianDigitsAndStartsOnSaturday() {
        let grid = Self.grid(Self.date(2026, 12, 17), calendar: .persian, locale: "fa_IR")

        #expect(grid.days.first(where: \.isInDisplayedMonth)?.label == "۱")
        #expect(grid.weekdaySymbols.first == "ش")
    }

    @Test func theJapaneseCalendarNamesTheEraInTheTitle() {
        let grid = Self.grid(Self.date(2026, 12, 17), calendar: .japanese, locale: "ja_JP")

        #expect(grid.title == "令和8年12月")
    }

    @Test func theEthiopicThirteenthMonthHasFiveOrSixDays() {
        let pagume = Self.date(2026, 9, 8)
        let grid = Self.grid(pagume, calendar: .ethiopicAmeteMihret, locale: "am_ET")

        #expect(grid.days.filter(\.isInDisplayedMonth).count == 5)
    }
}
