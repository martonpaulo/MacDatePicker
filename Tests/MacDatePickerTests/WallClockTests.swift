import AppKit
import MacDatePickerKit
import Testing

@testable import MacDatePicker

/// A click, a drag or a key changes only the part the person changed: the era, the day and the
/// wall-clock time otherwise stay, in a calendar with eras and a zone with daylight saving (#52).
@Suite struct WallClockTests {
    private static let newYork = TimeZone(identifier: "America/New_York") ?? .gmt

    private static func calendar(_ identifier: Calendar.Identifier = .gregorian, _ zone: TimeZone = .gmt) -> Calendar {
        var calendar = Calendar(identifier: identifier)
        calendar.timeZone = zone
        calendar.locale = Locale(identifier: "en_US")
        return calendar
    }

    private static func date(
        _ calendar: Calendar, era: Int? = nil, _ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0
    ) -> Date {
        let parts = DateComponents(era: era, year: year, month: month, day: day, hour: hour, minute: minute)
        return calendar.date(from: parts) ?? .distantPast
    }

    private static func month(_ calendar: Calendar, selected: Date, today: Date, allowed: ClosedRange<Date>? = nil)
        -> MonthView
    {
        MonthView(
            model: MonthView.Model(
                displayedMonth: selected, selection: selected...selected, today: today, allowed: allowed,
                calendar: calendar, locale: Locale(identifier: "en_US")))
    }

    private static func press(_ label: String, in view: MonthView) throws {
        let index = try #require(view.grid.days.firstIndex { $0.label == label && $0.isInDisplayedMonth })
        view.press(dayAt: index)
    }

    // The era of each date: Heisei in the Japanese calendar, the years before the Republic of
    // China, and the years before the common era.
    @Test(arguments: [(Calendar.Identifier.japanese, 235), (.republicOfChina, 0), (.gregorian, 0)])
    func aHandDragKeepsTheEra(identifier: Calendar.Identifier, era: Int) {
        let calendar = Self.calendar(identifier)
        let start = Self.date(calendar, era: era, 20, 6, 10, 9, 15)
        let view = ClockView(
            model: ClockView.Model(
                date: start, showsSeconds: false, allowed: nil, calendar: calendar,
                locale: Locale(identifier: "en_US")))
        view.activeHand = .minute

        view.moveActiveHand(to: view.point(atAngle: 180, distance: 70))

        #expect(view.model.date == Self.date(calendar, era: era, 20, 6, 10, 9, 30))
        #expect(calendar.component(.era, from: view.model.date) == era)
    }

    @Test func aClickOnTheDayOfADaylightSavingChangeKeepsTheTimeOfDay() throws {
        let calendar = Self.calendar(.gregorian, Self.newYork)
        // The clocks go forward on 8 March 2026 and back on 1 November.
        let view = Self.month(
            calendar, selected: Self.date(calendar, 2026, 3, 7, 14, 30), today: Self.date(calendar, 2026, 3, 1))

        try Self.press("8", in: view)
        #expect(view.model.selection?.lowerBound == Self.date(calendar, 2026, 3, 8, 14, 30))
        try Self.press("10", in: view)
        #expect(view.model.selection?.lowerBound == Self.date(calendar, 2026, 3, 10, 14, 30))

        let autumn = Self.month(
            calendar, selected: Self.date(calendar, 2026, 10, 31, 14, 30), today: Self.date(calendar, 2026, 10, 1))
        autumn.model.displayedMonth = Self.date(calendar, 2026, 11, 1)
        try Self.press("1", in: autumn)
        #expect(autumn.model.selection?.lowerBound == Self.date(calendar, 2026, 11, 1, 14, 30))
        try Self.press("3", in: autumn)
        #expect(autumn.model.selection?.lowerBound == Self.date(calendar, 2026, 11, 3, 14, 30))
    }

    // In both zones the clocks change at midnight, so the first cell of April's grid has no 00:00.
    @Test(arguments: ["Asia/Beirut", "Atlantic/Azores"])
    func aMonthWhoseFirstCellHasNoMidnightShowsItsDaysAndKeepsTheTime(zone: String) throws {
        let calendar = Self.calendar(.gregorian, try #require(TimeZone(identifier: zone)))
        let view = Self.month(
            calendar, selected: Self.date(calendar, 2026, 4, 16, 10), today: Self.date(calendar, 2026, 4, 20, 8))

        #expect(view.grid.days.first { $0.rangePosition == .single }?.label == "16")
        #expect(view.grid.days.first { $0.isToday }?.label == "20")

        try Self.press("17", in: view)
        #expect(view.model.selection?.lowerBound == Self.date(calendar, 2026, 4, 17, 10))
    }

    @Test func theOtherHalfOfTheDayIsSetOnTheWallClock() {
        let calendar = Self.calendar(.gregorian, Self.newYork)
        let view = ClockView(
            model: ClockView.Model(
                date: Self.date(calendar, 2026, 3, 8, 0, 30), showsSeconds: false, allowed: nil, calendar: calendar,
                locale: Locale(identifier: "en_US")))

        view.toggleDayPeriod()

        #expect(view.model.date == Self.date(calendar, 2026, 3, 8, 12, 30))
    }

    @Test func anArrowReachesTheDayOfTheLowerLimitAtTheLimitsTime() {
        let calendar = Self.calendar()
        let limit = Self.date(calendar, 2026, 12, 8, 14)
        let view = Self.month(
            calendar, selected: Self.date(calendar, 2026, 12, 9, 9), today: Self.date(calendar, 2026, 12, 1),
            allowed: limit...Date.distantFuture)

        view.moveLeft(nil)

        #expect(view.model.selection?.lowerBound == limit)
    }

    @Test func aDayPickedForAnEmptyFieldTakesTheWallClockTimeOfItsStart() throws {
        let calendar = Self.calendar(.gregorian, Self.newYork)
        let overlay = CalendarOverlay()
        var picked: [Date] = []
        overlay.onSelect = { picked.append($0) }
        overlay.present(
            date: Self.date(calendar, 2026, 3, 7, 14, 30), isEmpty: true, allowed: nil,
            today: Self.date(calendar, 2026, 3, 1), calendar: calendar, locale: Locale(identifier: "en_US"),
            under: NSView())

        try Self.press("8", in: try #require(overlay.monthView))

        #expect(picked == [Self.date(calendar, 2026, 3, 8, 14, 30)])
    }
}
