import AppKit
import MacDatePickerKit
import Testing

@testable import MacDatePicker

/// Unavailable days, as `UICalendarView`'s `canSelectDate`.
@Suite struct UnavailableDaysExtensionTests {
    private typealias Harness = FieldHarness

    /// December 2026 in the graphical style, with the weekend days and the 18th refused.
    private static func harness(asked: @escaping @MainActor (Date) -> Void = { _ in }) -> Harness {
        let harness = Harness(.yearMonthDay)
        harness.control.datePickerStyle = .clockAndCalendar
        let calendar = harness.calendar
        harness.control.canSelectDate = { day in
            asked(day)
            return !calendar.isDateInWeekend(day) && calendar.component(.day, from: day) != 18
        }
        harness.control.layoutSubtreeIfNeeded()
        harness.reset()
        return harness
    }

    private static func index(ofDay day: Int, in month: MonthView) -> Int {
        month.grid.days.firstIndex { $0.isInDisplayedMonth && $0.label == String(day) } ?? 0
    }

    @Test func aRefusedDayCannotBePressed() {
        let harness = Self.harness()
        let month = harness.control.graphical.monthView

        month.press(dayAt: Self.index(ofDay: 18, in: month))
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17))
        #expect(harness.receiver.actions == 0)

        month.press(dayAt: Self.index(ofDay: 21, in: month))
        #expect(harness.control.dateValue == Harness.date(2026, 12, 21))
        #expect(harness.receiver.actions == 1)
    }

    @Test func theArrowKeysGoPastRefusedDays() {
        let harness = Self.harness()
        let month = harness.control.graphical.monthView

        // From Thursday the 17th: the 18th, the 19th and the 20th are refused.
        month.moveRight(nil)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 21))
        month.moveLeft(nil)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17))
        // A week down from the 11th is the 18th, so the key goes on to the 25th.
        harness.start(at: Harness.date(2026, 12, 11))
        month.moveDown(nil)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 25))
    }

    @Test func anArrowKeyStopsWhenNoDayIsLeftBeforeTheLimit() {
        let harness = Self.harness()
        harness.control.maxDate = Harness.date(2026, 12, 20)
        harness.reset()

        harness.control.graphical.monthView.moveRight(nil)

        #expect(harness.control.dateValue == Harness.date(2026, 12, 17))
        #expect(harness.receiver.actions == 0)
    }

    @Test func aDateSetInCodeIsNotCheckedAndStaysSelected() {
        let harness = Self.harness()
        harness.control.dateValue = Harness.date(2026, 12, 18)
        let month = harness.control.graphical.monthView

        #expect(harness.control.dateValue == Harness.date(2026, 12, 18))
        #expect(month.grid.days[Self.index(ofDay: 18, in: month)].rangePosition == .single)
    }

    @Test func eachDayShownIsAskedOnceUntilTheMonthOrTheRuleChanges() {
        var asked: [Date] = []
        let harness = Self.harness { asked.append($0) }
        let month = harness.control.graphical.monthView
        #expect(asked.count == MonthGrid.dayCount)

        month.moveLeft(nil)
        month.press(dayAt: Self.index(ofDay: 8, in: month))
        #expect(asked.count == MonthGrid.dayCount)

        month.navigate(.next)
        #expect(asked.count == MonthGrid.dayCount * 2)

        harness.control.canSelectDate = nil
        #expect(!month.grid.days.contains { !$0.isSelectable })
    }

    @Test func aDayOutsideTheLimitsIsNotAsked() {
        var asked: [Date] = []
        let harness = Harness(.yearMonthDay)
        harness.control.datePickerStyle = .clockAndCalendar
        harness.control.minDate = Harness.date(2026, 12, 10, 0, 0, 0)
        harness.control.maxDate = Harness.date(2026, 12, 19, 0, 0, 0)
        harness.control.canSelectDate = {
            asked.append($0)
            return true
        }

        #expect(asked.count == 10)
    }

    @Test func assistiveTechnologyReadsARefusedDayAsUnavailable() {
        let harness = Self.harness()
        let month = harness.control.graphical.monthView
        let children = month.accessibilityChildren() as? [NSAccessibilityElement] ?? []
        let days = Array(children.dropFirst(MonthNavigationControl.allCases.count))

        #expect(!days[Self.index(ofDay: 18, in: month)].isAccessibilityEnabled())
        #expect(days[Self.index(ofDay: 17, in: month)].isAccessibilityEnabled())
    }

    @Test func theCalendarOverlayAsksTheSameRule() {
        let harness = Self.harness()
        harness.control.datePickerStyle = .textField
        harness.control.presentsCalendarOverlay = true
        let window = Offscreen.window(holding: harness.control)
        window.makeFirstResponder(harness.field)
        harness.field.select(.day)
        let month = harness.control.overlay.monthView

        #expect(month?.grid.days.contains { !$0.isSelectable } == true)
    }

    /// The least difference in brightness between a day number and the surface that still reads.
    private let legibleStrength: CGFloat = 0.12

    @Test(arguments: [false, true])
    func refusedDaysAreDrawnDimmed(dark: Bool) throws {
        let harness = Self.harness()
        let month = harness.control.graphical.monthView
        month.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        let bitmap = try #require(month.bitmapImageRepForCachingDisplay(in: month.bounds))
        month.cacheDisplay(in: month.bounds, to: bitmap)

        // How far the strongest point of a day's number is from the surface around it.
        func brightness(x: Int, y: Int) -> CGFloat {
            bitmap.colorAt(x: x, y: y)?.usingColorSpace(.deviceRGB)?.brightnessComponent ?? 0
        }
        func strength(ofDay day: Int, rect: CGRect? = nil) -> CGFloat {
            let rect = rect ?? month.dayRect(at: Self.index(ofDay: day, in: month))
            let surface = brightness(x: Int(rect.minX) + 1, y: Int(rect.minY) + 1)
            var strongest: CGFloat = 0
            for x in Int(rect.minX)..<Int(rect.maxX) {
                for y in Int(rect.minY)..<Int(rect.maxY) {
                    strongest = max(strongest, abs(brightness(x: x, y: y) - surface))
                }
            }
            return strongest
        }
        #expect(strength(ofDay: 18) < strength(ofDay: 16))
        // A refused day is no stronger than a day of another month, refused or not, and stays
        // readable against the surface.
        let otherMonth = try #require(month.grid.days.firstIndex { !$0.isInDisplayedMonth && $0.isSelectable })
        let refusedOtherMonth = month.grid.days.firstIndex { !$0.isInDisplayedMonth && !$0.isSelectable }
        func strength(at index: Int) -> CGFloat {
            strength(ofDay: 0, rect: month.dayRect(at: index))
        }
        #expect(strength(ofDay: 18) <= strength(at: otherMonth))
        if let refusedOtherMonth { #expect(strength(at: refusedOtherMonth) <= strength(at: otherMonth)) }
        #expect(strength(ofDay: 18) > legibleStrength)

        try Snapshot.write(month, named: "month-unavailable-days\(dark ? "-dark" : "")", dark: dark)
    }
}
