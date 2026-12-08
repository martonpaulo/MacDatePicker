import Foundation
import Testing

@testable import MacDatePickerKit

/// The rules around a daylight-saving change, in zones that have one. The other suites run in GMT.
@Suite struct DaylightSavingTests {
    // MARK: - A spring change at midnight

    /// April 2026 in a zone whose change on 29 March, the first cell of a Sunday-first grid, skips
    /// 00:00, so that day starts at 01:00.
    @Test(arguments: [Fixtures.beirut, Fixtures.azores])
    func everyCellOfAMonthAfterAChangeAtMidnightIsTheFirstInstantOfItsDay(zone: TimeZone) throws {
        try #require(zone != .gmt, "The zone is missing from the system's time zone data.")
        let calendar = Fixtures.calendar(timeZone: zone)
        let selected = Fixtures.date(2026, 4, 16, 10, in: zone)
        let grid = MonthGrid(
            displaying: selected,
            selection: selected...selected,
            today: Fixtures.date(2026, 4, 8, 9, in: zone),
            calendar: calendar,
            locale: Locale(identifier: "en_US")
        )

        #expect(grid.days.allSatisfy { $0.date == calendar.startOfDay(for: $0.date) })
        #expect(grid.days.first?.label == "29")
        #expect(grid.days.filter(\.isToday).map(\.label) == ["8"])
        #expect(grid.days.filter { $0.rangePosition == .single }.map(\.label) == ["16"])
    }

    // MARK: - The hour an autumn change repeats

    /// 01:30 on 1 November 2026 in New York happens twice: at 05:30 UTC, then at 06:30 UTC.
    private let secondOneThirty = Fixtures.date(2026, 11, 1, 6, 30)

    private func segments(_ date: Date, _ elements: DatePickerElements = .hourMinute) throws -> DateFieldSegments {
        try #require(Fixtures.newYork != .gmt, "The zone is missing from the system's time zone data.")
        return DateFieldSegments(
            date: date, elements: elements, calendar: Fixtures.calendar(timeZone: Fixtures.newYork),
            locale: Locale(identifier: "en_US"), timeZone: Fixtures.newYork)
    }

    @Test func typingAMinuteInTheRepeatedHourStaysInThatHour() throws {
        let editing = DateFieldEditing(try segments(secondOneThirty))
        var typed = editing.typing("4", into: .minute)
        typed = editing.typing("5", into: .minute, after: typed?.entry)

        #expect(typed?.date == Fixtures.date(2026, 11, 1, 6, 45))
    }

    @Test func aMinuteStepWithAnIntervalInTheRepeatedHourStaysInThatHour() throws {
        let editing = DateFieldEditing(try segments(secondOneThirty))

        #expect(editing.stepped(.minute, .up, interval: MinuteInterval(15)) == Fixtures.date(2026, 11, 1, 6, 45))
    }

    @Test func pastingTheFieldsOwnTextInTheRepeatedHourKeepsTheDate() throws {
        let segments = try segments(secondOneThirty, [.yearMonthDay, .hourMinute])

        #expect(segments.date(pasting: segments.text) == secondOneThirty)
    }

    @Test func anEditInTheFirstOccurrenceStaysInTheFirst() throws {
        let editing = DateFieldEditing(try segments(Fixtures.date(2026, 11, 1, 5, 30)))

        #expect(editing.stepped(.minute, .up, interval: MinuteInterval(15)) == Fixtures.date(2026, 11, 1, 5, 45))
    }

    // MARK: - An earlier era

    @Test func anEditOfTheTimeOfADateOfAnEarlierEraKeepsTheEra() throws {
        try #require(Fixtures.tokyo != .gmt, "The zone is missing from the system's time zone data.")
        let calendar = Fixtures.calendar(.japanese, timeZone: Fixtures.tokyo)
        let heisei20 = try #require(
            calendar.date(from: DateComponents(era: 235, year: 20, month: 6, day: 10, hour: 9, minute: 15)))
        let editing = DateFieldEditing(
            DateFieldSegments(
                date: heisei20, elements: [.yearMonthDay, .hourMinute], calendar: calendar,
                locale: Locale(identifier: "ja_JP"), timeZone: Fixtures.tokyo))
        let moved = editing.stepped(.minute, .up, interval: MinuteInterval(15))

        #expect(calendar.dateComponents([.era, .year, .hour, .minute], from: moved).era == 235)
        #expect(moved == heisei20.addingTimeInterval(15 * 60))
    }
}
