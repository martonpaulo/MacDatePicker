import Foundation
import Testing

@testable import MacDatePickerKit

@Suite struct MonthYearJumpTests {
    private let calendar = Fixtures.calendar()
    private let english = Locale(identifier: "en_US")

    // MARK: - Months

    @Test func aGregorianYearOffersTwelveNamedMonths() {
        let months = MonthYearJump.months(inYearOf: Fixtures.date(2026, 7, 4), calendar: calendar, locale: english)

        #expect(months.map(\.month) == Array(1...12))
        #expect(months.first?.label == "January")
        #expect(months.last?.start == Fixtures.date(2026, 12, 1))
    }

    @Test func onlyMonthsWithAnAllowedInstantAreOffered() {
        let allowed = Fixtures.date(2026, 10, 15, 9)...Fixtures.date(2027, 3, 1)
        let months = MonthYearJump.months(
            inYearOf: Fixtures.date(2026, 12, 8), allowed: allowed, calendar: calendar, locale: english)

        #expect(months.map(\.month) == [10, 11, 12])
        #expect(months.first?.start == allowed.lowerBound)
    }

    @Test func aHebrewLeapYearHasThirteenMonthsAndACommonYearTwelve() {
        let hebrew = Fixtures.calendar(.hebrew)
        let leap = MonthYearJump.months(
            inYearOf: Fixtures.month(.hebrew, year: 5787, month: 1), calendar: hebrew, locale: english)
        let common = MonthYearJump.months(
            inYearOf: Fixtures.month(.hebrew, year: 5786, month: 1), calendar: hebrew, locale: english)

        #expect(leap.map(\.month) == Array(1...13))
        #expect(common.map(\.month) == [1, 2, 3, 4, 5, 7, 8, 9, 10, 11, 12, 13])
    }

    @Test func anEthiopicYearAlwaysHasThirteenMonths() {
        let ethiopic = Fixtures.calendar(.ethiopicAmeteMihret)
        let months = MonthYearJump.months(inYearOf: Fixtures.date(2026, 12, 8), calendar: ethiopic, locale: english)

        #expect(months.count == 13)
    }

    @Test func aChineseLeapMonthHasItsOwnEntry() {
        // The Chinese year that starts on 29 January 2025 has a leap sixth month.
        let months = MonthYearJump.months(
            inYearOf: Fixtures.date(2025, 3, 1), calendar: Fixtures.calendar(.chinese), locale: english)

        #expect(months.count == 13)
        #expect(months.filter(\.isLeapMonth).map(\.month) == [6])
    }

    // MARK: - Years

    @Test func withoutARangeAHundredYearsLieOnEachSide() {
        let years = MonthYearJump.years(around: Fixtures.date(2026, 12, 8), calendar: calendar, locale: english)

        #expect(years.count == 2 * MonthYearJump.yearsEachSide + 1)
        #expect(years.first?.year == 1926)
        #expect(years.last?.year == 2126)
        #expect(years.map(\.label).contains("2026"))
    }

    @Test func theRangeEndsTheListOfYears() {
        let allowed = Fixtures.date(2024, 6, 1)...Fixtures.date(2027, 2, 1)
        let years = MonthYearJump.years(
            around: Fixtures.date(2026, 12, 8), allowed: allowed, calendar: calendar, locale: english)

        #expect(years.map(\.year) == [2024, 2025, 2026, 2027])
        #expect(years.first?.start == allowed.lowerBound)
    }

    @Test func aJapaneseYearThatChangesEraIsTwoYears() {
        // The Reiwa era began on 1 May 2019, the 31st year of Heisei.
        let japanese = Fixtures.calendar(.japanese)
        let allowed = Fixtures.date(2018, 6, 1)...Fixtures.date(2020, 6, 1)
        let years = MonthYearJump.years(
            around: Fixtures.date(2019, 8, 1), allowed: allowed, calendar: japanese,
            locale: Locale(identifier: "ja_JP"))

        #expect(years.map(\.year) == [30, 31, 1, 2])
        #expect(Set(years.map(\.era)).count == 2)
        #expect(years[2].start == Fixtures.date(2019, 5, 1))
        #expect(years[2].label != years[1].label)
        #expect(
            MonthYearJump.months(inYearOf: years[2].start, calendar: japanese, locale: english).map(\.month)
                == Array(5...12))
    }

    // MARK: - Year and month

    @Test func aYearAndMonthStartsAtTheFirstInstantOfItsMonth() {
        #expect(
            YearMonth(containing: Fixtures.date(2026, 12, 8, 15), calendar: calendar).start
                == Fixtures.date(2026, 12, 1))
    }

    @Test func changingTheYearKeepsTheMonth() {
        let february = YearMonth(containing: Fixtures.date(2028, 2, 29), calendar: calendar)
        let years = MonthYearJump.years(around: february.start, calendar: calendar, locale: english)
        let later = years.first { $0.year == 2031 }

        #expect(later.map { february.setting(year: $0, calendar: calendar).start } == Fixtures.date(2031, 2, 1))
    }

    @Test func aChangeIsKeptInsideTheAllowedRange() {
        let allowed = Fixtures.date(2025, 9, 10)...Fixtures.date(2027, 4, 1)
        let july = YearMonth(containing: Fixtures.date(2026, 7, 1), allowed: allowed, calendar: calendar)
        let years = MonthYearJump.years(around: july.start, allowed: allowed, calendar: calendar, locale: english)

        #expect(
            years.first.map { july.setting(year: $0, allowed: allowed, calendar: calendar).start } == allowed.lowerBound
        )
        #expect(
            years.last.map { july.setting(year: $0, allowed: allowed, calendar: calendar).start }
                == Fixtures.date(2027, 4, 1))
        #expect(
            YearMonth(containing: Fixtures.date(2020, 1, 1), allowed: allowed, calendar: calendar).start
                == allowed.lowerBound)
    }

    @Test func aHebrewLeapMonthBecomesTheNextMonthOfACommonYear() {
        let hebrew = Fixtures.calendar(.hebrew)
        let adarI = YearMonth(containing: Fixtures.month(.hebrew, year: 5787, month: 6), calendar: hebrew)
        let years = MonthYearJump.years(around: adarI.start, calendar: hebrew, locale: english)
        let common = years.first { $0.year == 5786 }
        let moved = common.map { adarI.setting(year: $0, calendar: hebrew).start }

        #expect(moved == Fixtures.month(.hebrew, year: 5786, month: 7))
    }

    /// The title's month and year parts make the title again, so each part opens its own list
    /// (#86).
    @Test func theTitleSplitsIntoItsMonthAndItsYear() throws {
        let date = Fixtures.date(2026, 12, 8)
        let english = try #require(
            MonthGrid.titleParts(of: date, calendar: Fixtures.calendar(), locale: Locale(identifier: "en_US")))
        let text = english.title as NSString
        #expect(english.title == "December 2026")
        #expect(text.substring(with: english.month) == "December" && text.substring(with: english.year) == "2026")

        let japanese = try #require(
            MonthGrid.titleParts(of: date, calendar: Fixtures.calendar(.japanese), locale: Locale(identifier: "ja_JP")))
        let words = japanese.title as NSString
        #expect(words.substring(with: japanese.month).contains("12"))
        #expect(words.substring(with: japanese.year).contains("8"))
        #expect(NSIntersectionRange(japanese.month, japanese.year).length == 0)
    }

    /// The title of the parts is the title of the grid, in every locale tried.
    @Test(arguments: ["en_US", "pt_BR", "de_DE", "ja_JP", "ar_EG", "he_IL", "ru_RU", "zh_CN"])
    func thePartsTitleIsTheGridTitle(locale identifier: String) throws {
        let date = Fixtures.date(2026, 12, 8)
        let locale = Locale(identifier: identifier)
        let parts = try #require(MonthGrid.titleParts(of: date, calendar: Fixtures.calendar(), locale: locale))
        // The short month name makes no title longer (#160), and the Gregorian title has no
        // era to drop (#161).
        let short = MonthGrid.titleParts(of: date, calendar: Fixtures.calendar(), locale: locale, form: .shortMonth)
        #expect(short?.title.count ?? .max <= parts.title.count)
        #expect(
            MonthGrid.titleParts(of: date, calendar: Fixtures.calendar(), locale: locale, form: .shortMonthWithoutEra)
                == nil)
        let grid = MonthGrid(
            displaying: date, selection: nil, today: date, calendar: Fixtures.calendar(), locale: locale)
        #expect(parts.title == grid.title)
    }
}
