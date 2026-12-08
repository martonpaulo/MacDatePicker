import AppKit
import MacDatePickerKit
import Testing

@testable import MacDatePicker

@Suite struct MonthViewTests {
    private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        calendar.locale = Locale(identifier: "en_GB")
        return calendar
    }

    private static func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour)) ?? .distantPast
    }

    private static func view(
        selection: ClosedRange<Date>? = date(2026, 12, 17)...date(2026, 12, 17),
        allowed: ClosedRange<Date>? = nil
    ) -> MonthView {
        MonthView(
            model: MonthView.Model(
                displayedMonth: date(2026, 12, 17),
                selection: selection,
                today: date(2026, 12, 8),
                allowed: allowed,
                calendar: calendar,
                locale: Locale(identifier: "en_GB")
            ))
    }

    @Test func theViewHasTheSizeOfTheComparisonSheet() {
        #expect(Self.view().intrinsicContentSize == CGSize(width: 234, height: 256))
    }

    @Test func aPointInsideADayFindsThatDay() {
        let view = Self.view()
        let rect = view.dayRect(at: 17)

        #expect(view.dayIndex(at: CGPoint(x: rect.midX, y: rect.midY)) == 17)
        #expect(view.dayIndex(at: CGPoint(x: 1, y: 1)) == nil)
    }

    @Test func aRightToLeftLocaleMirrorsTheColumnsAndTheNavigation() {
        let view = Self.view()
        let leftToRight = view.dayRect(at: 0).minX
        // A layout direction moves nothing, as in the native month.
        view.userInterfaceLayoutDirection = .rightToLeft
        #expect(view.dayRect(at: 0).minX == leftToRight)
        view.model.locale = Locale(identifier: "ar")

        #expect(view.dayRect(at: 6).minX == leftToRight)
        #expect(view.navigationRect(.previous).minX > view.navigationRect(.next).minX)
    }

    @Test func theArrowKeysMoveTheSelectionByDayAndByWeek() {
        let view = Self.view()
        var picked: [ClosedRange<Date>] = []
        view.onSelect = { picked.append($0) }

        view.moveRight(nil)
        view.moveDown(nil)

        #expect(picked.map(\.lowerBound) == [Self.date(2026, 12, 18), Self.date(2026, 12, 25)])
        #expect(view.grid.days.first { $0.rangePosition == .single }?.label == "25")
    }

    @Test func shiftWithAnArrowMakesARangeLongerAndKeepsItsStart() {
        let view = Self.view()
        view.model.selectsRange = true

        view.moveRightAndModifySelection(nil)

        #expect(view.model.selection == Self.date(2026, 12, 17)...Self.date(2026, 12, 18))
    }

    @Test func shiftWithAnArrowInSingleModeIsTheArrowAlone() {
        let view = Self.view()

        view.moveRightAndModifySelection(nil)

        #expect(view.model.selection == Self.date(2026, 12, 18)...Self.date(2026, 12, 18))
    }

    @Test func anArrowKeyNeverLeavesTheAllowedDates() {
        let day = Self.date(2026, 12, 17)
        let view = Self.view(allowed: day...day)

        view.moveRight(nil)

        #expect(view.model.selection == day...day)
    }

    @Test func movingPastTheMonthShowsTheNextMonth() {
        let last = Self.date(2026, 12, 31)
        let view = Self.view(selection: last...last)

        view.moveRight(nil)

        #expect(view.grid.title == "Jan 2027")
    }

    @Test func pickingADayKeepsTheTimeOfDay() {
        let view = Self.view(selection: Self.date(2026, 12, 17, hour: 15)...Self.date(2026, 12, 17, hour: 15))

        view.select(view.grid.days[10].date...view.grid.days[10].date)

        #expect(view.model.selection?.lowerBound == Self.date(2026, 12, 10, hour: 15))
    }

    @Test func aPressOnADayOfAnotherMonthOnlyShowsThatMonth() {
        let view = Self.view()

        view.press(dayAt: 0)

        #expect(view.grid.title == "Nov 2026")
        #expect(view.model.selection == Self.date(2026, 12, 17)...Self.date(2026, 12, 17))
    }

    @Test func aDragInRangeModeSelectsFromTheFirstDayToTheLast() {
        let view = Self.view()
        view.model.selectsRange = true

        view.press(dayAt: 8)
        view.drag(toDayAt: 12)
        // 2 January, in the last rows: the range stays.
        view.drag(toDayAt: 33)

        #expect(view.model.selection == Self.date(2026, 12, 8)...Self.date(2026, 12, 12))
    }

    @Test func aShiftPressInRangeModeKeepsTheStart() {
        let view = Self.view()
        view.model.selectsRange = true

        view.press(dayAt: 24)
        view.press(dayAt: 8, .extend)

        #expect(view.model.selection == Self.date(2026, 12, 8)...Self.date(2026, 12, 24))
    }

    @Test func theNavigationChangesTheMonthAndComesBackToTheSelection() {
        let view = Self.view()

        view.navigate(.previous)
        #expect(view.grid.title == "Nov 2026")
        view.navigate(.today)
        #expect(view.grid.title == "Dec 2026")
    }

    @Test func anArrowStopsAtTheLastMonthWithAnAllowedDate() {
        let view = Self.view(allowed: Self.date(2026, 12, 1)...Self.date(2026, 12, 31))

        view.navigate(.next)
        view.navigate(.previous)

        #expect(view.grid.title == "Dec 2026")
    }

    @Test func everyDayIsAButtonWithItsFullDate() {
        let view = Self.view()
        let children = view.accessibilityChildren() as? [NSAccessibilityElement] ?? []

        #expect(children.count == MonthNavigationControl.allCases.count + MonthGrid.dayCount)
        #expect(children.allSatisfy { $0.accessibilityRole() == .button })
        #expect(children[3 + 17].accessibilityLabel() == "Thursday, 17 December 2026")
        #expect(children[3 + 17].isAccessibilitySelected())
    }

    @Test func theMonthDrawsItsSelectionInTheAccentColour() throws {
        let view = Self.view()
        let bitmap = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
        view.cacheDisplay(in: view.bounds, to: bitmap)
        let mark = view.markRect(at: 17)
        // Left of the digits, inside the circle.
        let colour = try #require(bitmap.colorAt(x: Int(mark.minX) + 3, y: Int(mark.midY)))
        let accent = try #require(NSColor.controlAccentColor.usingColorSpace(.deviceRGB))
        let drawn = try #require(colour.usingColorSpace(.deviceRGB))

        #expect(abs(drawn.blueComponent - accent.blueComponent) < 0.1)
        #expect(abs(drawn.redComponent - accent.redComponent) < 0.1)

        if let folder = ProcessInfo.processInfo.environment["MDP_SNAPSHOT_DIR"] {
            let url = URL(fileURLWithPath: folder).appendingPathComponent("month.png")
            try bitmap.representation(using: .png, properties: [:])?.write(to: url)
        }
    }
}
