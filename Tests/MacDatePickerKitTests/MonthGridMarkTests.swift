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

    @Test func aRefusedDayIsNotSelectableAndADayOutsideTheAllowedDatesIsNotAsked() {
        var asked = 0
        let allowed = Fixtures.date(2026, 12, 10)...Fixtures.date(2026, 12, 19)
        let month = MonthGrid(
            displaying: december, selection: december...december, today: december, allowed: allowed,
            calendar: calendar, locale: Locale(identifier: "en_US"))
        let refused = month.refusing { day in
            asked += 1
            return day != december
        }

        #expect(asked == 10)
        #expect(refused.days.filter(\.isSelectable).count == 9)
        #expect(refused.days.first { $0.date == december }?.rangePosition == .single)
    }

    @Test func severalSeparateDaysAreEachASingleSelection() {
        let days = DaySelection.Days(
            [
                DateComponents(era: 1, year: 2026, month: 12, day: 8),
                DateComponents(era: 1, year: 2026, month: 12, day: 9),
            ], calendar: calendar)
        let selected = grid(selection: december...december).selecting(days, calendar: calendar)

        #expect(selected.days.filter { $0.rangePosition == .single }.map(\.label) == ["8", "9"])
        #expect(grid().selecting(DaySelection.Days(), calendar: calendar).days.allSatisfy { $0.rangePosition == nil })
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
