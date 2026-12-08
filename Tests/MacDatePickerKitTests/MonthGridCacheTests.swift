import Foundation
import Testing

@testable import MacDatePickerKit

@Suite struct MonthGridCacheTests {
    private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    private static func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day)) ?? .distantPast
    }

    private static func full(_ month: Date, _ selection: ClosedRange<Date>?, locale: String = "en_GB") -> MonthGrid {
        MonthGrid(
            displaying: month, selection: selection, today: date(2026, 12, 8), calendar: calendar,
            locale: Locale(identifier: locale))
    }

    private static func cached(
        _ cache: MonthGridCache, _ month: Date, _ selection: ClosedRange<Date>?, locale: String = "en_GB"
    ) -> MonthGrid {
        cache.grid(
            displaying: month, selection: selection, today: date(2026, 12, 8), allowed: nil, calendar: calendar,
            locale: Locale(identifier: locale))
    }

    @Test func aKeptMonthEqualsAFreshOneForEverySelection() {
        let cache = MonthGridCache()
        let december = Self.date(2026, 12, 17)
        let range = Self.date(2026, 12, 8)...Self.date(2026, 12, 12)

        #expect(Self.cached(cache, december, december...december) == Self.full(december, december...december))
        #expect(Self.cached(cache, december, range) == Self.full(december, range))
        #expect(Self.cached(cache, december, nil) == Self.full(december, nil))
    }

    @Test func goingAwayAndBackGivesTheSameMonth() {
        let cache = MonthGridCache()
        let december = Self.date(2026, 12, 17)
        let january = Self.date(2027, 1, 5)

        _ = Self.cached(cache, december, nil)
        #expect(Self.cached(cache, january, nil) == Self.full(january, nil))
        #expect(Self.cached(cache, december, nil) == Self.full(december, nil))
    }

    @Test func aNewLocaleFormatsTheMonthAgain() {
        let cache = MonthGridCache()
        let december = Self.date(2026, 12, 17)

        _ = Self.cached(cache, december, nil)

        #expect(Self.cached(cache, december, nil, locale: "pt_BR") == Self.full(december, nil, locale: "pt_BR"))
    }

    @Test func manyMonthsStayCorrectPastTheLimit() {
        let cache = MonthGridCache()
        for offset in 0..<60 {
            let month = Self.calendar.date(byAdding: .month, value: offset, to: Self.date(2026, 1, 15)) ?? .distantPast
            #expect(Self.cached(cache, month, nil) == Self.full(month, nil))
        }
    }
}
