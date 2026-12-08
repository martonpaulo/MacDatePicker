import Foundation
import Testing

@testable import MacDatePickerKit

@Suite struct MonthGridMarkTests {
    private let calendar = Fixtures.calendar()
    private let december = Fixtures.date(2026, 12, 17)

    private func grid(selection: ClosedRange<Date>? = nil) -> MonthGrid {
        MonthGrid(
            displaying: december, selection: selection, today: Fixtures.date(2026, 12, 8), calendar: calendar,
            locale: Locale(identifier: "en_US"))
    }

    @Test func aGridHasNoMarksByDefault() {
        #expect(grid().days.allSatisfy { $0.mark == nil })
    }

    @Test func eachDayTakesTheMarkGivenForItsFirstInstant() {
        let marks: [Date: MonthGrid.Day.Mark] = [
            Fixtures.date(2026, 12, 8): .dot, Fixtures.date(2026, 12, 25): .custom,
        ]
        let marked = grid().marking { marks[$0] }

        #expect(
            marked.days.filter { $0.mark != nil }.map(\.date) == [
                Fixtures.date(2026, 12, 8), Fixtures.date(2026, 12, 25),
            ])
        #expect(marked.days.first { $0.date == Fixtures.date(2026, 12, 25) }?.mark == .custom)
    }

    @Test func markingChangesNothingElse() {
        let selection = Fixtures.date(2026, 12, 3)...Fixtures.date(2026, 12, 5)
        let plain = grid(selection: selection)
        let marked = plain.marking { _ in .image }

        #expect(marked.title == plain.title)
        #expect(marked.days.map(\.label) == plain.days.map(\.label))
        #expect(marked.days.map(\.rangePosition) == plain.days.map(\.rangePosition))
    }

    @Test func aNewSelectionKeepsTheMarks() {
        let marked = grid().marking { $0 == Fixtures.date(2026, 12, 8) ? .dot : nil }
        let selected = marked.selecting(Fixtures.date(2026, 12, 8)...Fixtures.date(2026, 12, 8), calendar: calendar)

        #expect(selected.days.first { $0.date == Fixtures.date(2026, 12, 8) }?.mark == .dot)
        #expect(selected.days.first { $0.date == Fixtures.date(2026, 12, 8) }?.rangePosition == .single)
    }
}
