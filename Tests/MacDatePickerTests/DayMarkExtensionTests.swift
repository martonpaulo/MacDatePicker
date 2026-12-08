import AppKit
import MacDatePickerKit
import Testing

@testable import MacDatePicker

/// Marks on days, as the decorations of `UICalendarView`.
@Suite struct DayMarkExtensionTests {
    private typealias Harness = FieldHarness

    private final class Asked {
        var days: [Date] = []
    }

    /// December 2026 in the graphical style, with a dot on every third day and a star on the 17th.
    private static func harness(asked: Asked = Asked()) throws -> Harness {
        let harness = Harness(.yearMonthDay)
        harness.control.datePickerStyle = .clockAndCalendar
        let calendar = harness.calendar
        let star = try #require(NSImage(systemSymbolName: "star.fill", accessibilityDescription: nil))
        harness.control.dayMark = { day in
            asked.days.append(day)
            let number = calendar.component(.day, from: day)
            if number == 17 { return .image(star, size: .large) }
            guard number.isMultiple(of: 3) else { return nil }
            var mark = MacDatePickerMark.dot(
                color: number == 9 ? .systemRed : nil, size: number == 3 ? .small : .medium)
            mark.accessibilityLabel = number == 9 ? "3" : nil
            return mark
        }
        harness.control.layoutSubtreeIfNeeded()
        return harness
    }

    private static func index(ofDay day: Int, in month: MonthView) -> Int {
        month.grid.days.firstIndex { $0.isInDisplayedMonth && $0.label == String(day) } ?? 0
    }

    @Test func eachDayShownGetsItsMarkKind() throws {
        let month = try Self.harness().control.graphical.monthView

        #expect(month.grid.days[Self.index(ofDay: 9, in: month)].mark == .dot)
        #expect(month.grid.days[Self.index(ofDay: 17, in: month)].mark == .image)
        #expect(month.grid.days[Self.index(ofDay: 10, in: month)].mark == nil)
    }

    @Test func aSelectionOrARedrawAsksNothingAndAnotherMonthAsksForItsDays() throws {
        let asked = Asked()
        let harness = try Self.harness(asked: asked)
        let month = harness.control.graphical.monthView
        #expect(asked.days.count == MonthGrid.dayCount)

        month.moveRight(nil)
        month.press(dayAt: Self.index(ofDay: 3, in: month))
        let bitmap = try #require(month.bitmapImageRepForCachingDisplay(in: month.bounds))
        month.cacheDisplay(in: month.bounds, to: bitmap)
        #expect(asked.days.count == MonthGrid.dayCount)
        #expect(month.grid.days[Self.index(ofDay: 9, in: month)].mark == .dot)

        month.navigate(.next)
        #expect(asked.days.count == MonthGrid.dayCount * 2)
    }

    @Test func reloadingNamedDaysAsksOnlyForThem() throws {
        let asked = Asked()
        let harness = try Self.harness(asked: asked)
        asked.days = []

        harness.control.reloadDayMarks(for: [Harness.date(2026, 12, 9), Harness.date(2026, 12, 10)])

        #expect(asked.days == [Harness.date(2026, 12, 9, 0, 0, 0), Harness.date(2026, 12, 10, 0, 0, 0)])
    }

    @Test func theMonthKeepsItsSizeAndOnlyMakesRoomUnderTheNumbers() throws {
        let harness = try Self.harness()
        #expect(harness.control.intrinsicContentSize == CGSize(width: 234, height: 256))
    }

    @Test func assistiveTechnologyReadsTheWordsOfAMark() throws {
        let month = try Self.harness().control.graphical.monthView
        let days = Array((month.accessibilityChildren() as? [NSAccessibilityElement] ?? []).dropFirst(3))

        #expect(days[Self.index(ofDay: 9, in: month)].accessibilityLabel() == "Wednesday, December 9, 2026, 3")
        #expect(days[Self.index(ofDay: 6, in: month)].accessibilityLabel() == "Sunday, December 6, 2026")
    }

    @Test(arguments: [false, true])
    func aMarkIsDrawnUnderTheDayNumber(dark: Bool) throws {
        let harness = try Self.harness()
        let month = harness.control.graphical.monthView
        month.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        let bitmap = try #require(month.bitmapImageRepForCachingDisplay(in: month.bounds))
        month.cacheDisplay(in: month.bounds, to: bitmap)

        // The red dot of the 9th, at the centre of the room for marks.
        let rect = month.dayRect(at: Self.index(ofDay: 9, in: month))
        let point = try #require(
            bitmap.colorAt(x: Int(rect.midX), y: Int(rect.maxY - MonthMetrics.markInset))?.usingColorSpace(.deviceRGB))
        #expect(point.redComponent > point.blueComponent + 0.3)

        try Snapshot.write(month, named: "month-marks\(dark ? "-dark" : "")", dark: dark)
    }
}
