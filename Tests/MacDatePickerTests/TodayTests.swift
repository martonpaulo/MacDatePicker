import AppKit
import MacDatePickerKit
import Testing

@testable import MacDatePicker

/// Today has one source, the control's `now`, which a test sets and the control reads again when
/// the calendar day changes (#47).
@Suite struct TodayTests {
    private typealias Harness = FieldHarness

    /// A clock a test moves, as the time that passes while a control lives.
    private final class MovingClock {
        var date: Date

        init(_ date: Date) { self.date = date }
    }

    private static func today(in month: MonthView) -> String? {
        month.grid.days.first { $0.isToday && $0.isInDisplayedMonth }?.label
    }

    @Test func theMonthMarksTheDayTheControlIsGiven() {
        let harness = Harness(.yearMonthDay)
        harness.control.datePickerStyle = .clockAndCalendar
        #expect(Self.today(in: harness.control.graphical.monthView) == "17")

        harness.control.now = { Harness.date(2026, 12, 9) }
        #expect(Self.today(in: harness.control.graphical.monthView) == "9")
    }

    @Test func aControlAliveAcrossMidnightMarksTheNewDay() {
        let clock = MovingClock(Harness.date(2026, 12, 17, 23, 59, 59))
        let harness = Harness(.yearMonthDay)
        harness.control.datePickerStyle = .clockAndCalendar
        harness.control.now = { clock.date }
        let month = harness.control.graphical.monthView
        #expect(Self.today(in: month) == "17")

        clock.date = Harness.date(2026, 12, 18, 0, 0, 1)
        NotificationCenter.default.post(name: .NSCalendarDayChanged, object: nil)

        #expect(Self.today(in: month) == "18")
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17))
        #expect(harness.receiver.actions == 0)
    }

    @Test func theCalendarOverlayMarksTheDayTheControlIsGiven() throws {
        let clock = MovingClock(Harness.date(2026, 12, 9))
        let harness = Harness()
        harness.control.now = { clock.date }
        let window = Offscreen.window(holding: harness.control)
        harness.control.presentsCalendarOverlay = true
        #expect(window.makeFirstResponder(harness.field))
        let month = try #require(harness.control.overlay.monthView)
        #expect(Self.today(in: month) == "9")

        clock.date = Harness.date(2026, 12, 10)
        NotificationCenter.default.post(name: .NSCalendarDayChanged, object: nil)

        #expect(Self.today(in: month) == "10")
    }
}
