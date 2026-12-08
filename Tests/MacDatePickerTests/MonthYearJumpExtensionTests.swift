import AppKit
import MacDatePickerKit
import Testing

@testable import MacDatePicker

/// The jump to a month and year from the month title. The menu is built and its items are
/// performed without being shown.
@Suite struct MonthYearJumpExtensionTests {
    private typealias Harness = FieldHarness

    private static func harness(locale: String = "en_US", calendar: Calendar.Identifier = .gregorian) -> Harness {
        let harness = Harness(.yearMonthDay, locale: locale, calendar: calendar)
        harness.control.datePickerStyle = .clockAndCalendar
        harness.control.allowsMonthYearJump = true
        harness.control.layoutSubtreeIfNeeded()
        harness.reset()
        return harness
    }

    private static func perform(_ title: String, in menu: NSMenu) throws {
        let index = try #require(menu.items.firstIndex { $0.title == title })
        menu.performActionForItem(at: index)
    }

    @Test func theMenuListsTheMonthsOfTheYearThenTheYears() throws {
        let month = Self.harness().control.graphical.monthView
        let menu = month.jumpMenu()
        let years = try #require(menu.items.last?.submenu)

        #expect(menu.items.prefix(12).map(\.title).first == "January")
        #expect(menu.items.filter { $0.state == .on }.map(\.title) == ["December"])
        #expect(menu.items[12].isSeparatorItem)
        #expect(menu.items.last?.title == "2026")
        #expect(years.items.count == MonthYearJump.yearsEachSide * 2 + 1)
        #expect(years.items.filter { $0.state == .on }.map(\.title) == ["2026"])
    }

    @Test func choosingAMonthOrAYearShowsItAndKeepsTheSelection() throws {
        let harness = Self.harness()
        let month = harness.control.graphical.monthView

        try Self.perform("March", in: month.jumpMenu())
        #expect(month.grid.title == "Mar 2026")

        let years = try #require(month.jumpMenu().items.last?.submenu)
        try Self.perform("2031", in: years)
        #expect(month.grid.title == "Mar 2031")
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17))
        #expect(harness.receiver.actions == 0)
    }

    @Test func onlyMonthsAndYearsInsideTheLimitsAreOffered() throws {
        let harness = Self.harness()
        harness.control.minDate = Harness.date(2026, 10, 20)
        harness.control.maxDate = Harness.date(2027, 2, 10)
        let month = harness.control.graphical.monthView
        let menu = month.jumpMenu()
        let years = try #require(menu.items.last?.submenu)

        #expect(menu.items.prefix { !$0.isSeparatorItem }.map(\.title) == ["October", "November", "December"])
        #expect(years.items.map(\.title) == ["2026", "2027"])

        // December does not exist inside the limits in 2027: the last allowed month is shown.
        try Self.perform("2027", in: years)
        #expect(month.grid.title == "Feb 2027")
    }

    @Test func aCalendarWithThirteenMonthsListsThemAll() {
        let month = Self.harness(locale: "he_IL", calendar: .hebrew).control.graphical.monthView
        #expect(month.jumpMenu().items.prefix { !$0.isSeparatorItem }.count == 13)
    }

    @Test func aPressOnTheTitleIsTheMenusOnlyWhenTheJumpIsOn() {
        let harness = Self.harness()
        let month = harness.control.graphical.monthView
        let title = month.titleRect

        #expect(month.jumpRect.contains(CGPoint(x: title.maxX + 6, y: title.midY)))
        #expect(month.navigationControl(at: CGPoint(x: title.midX, y: title.midY)) == nil)

        month.model.locale = Locale(identifier: "ar")
        #expect(month.titleRect.maxX > month.bounds.midX)
    }

    @Test func assistiveTechnologyReadsTheTitleAsAPopUpButtonAfterTheDays() throws {
        let month = Self.harness().control.graphical.monthView
        let children = month.accessibilityChildren() as? [NSAccessibilityElement] ?? []
        let title = try #require(children.last)

        #expect(children.count == MonthNavigationControl.allCases.count + MonthGrid.dayCount + 1)
        #expect(title.accessibilityRole() == .popUpButton)
        #expect(title.accessibilityLabel() == "Dec 2026")
    }

    @Test(arguments: [false, true])
    func theTitleShowsThatItOpensAMenu(dark: Bool) throws {
        let month = Self.harness().control.graphical.monthView
        try Snapshot.write(month, named: "month-jump-title\(dark ? "-dark" : "")", dark: dark)
    }

    @Test func theFieldOfAMonthAndAYearIsTheNativeElementSet() {
        let harness = Harness(.yearMonth)

        #expect(harness.field.segments.fields == [.month, .year])
        harness.field.select(.month)
        harness.press(.up)
        #expect(harness.control.dateValue == Harness.date(2027, 1, 17))
    }

    // MARK: Space

    /// The menus a month was asked to show, and where.
    private final class Shown {
        var menus: [(menu: NSMenu, item: NSMenuItem?)] = []
    }

    private static func focused(_ harness: Harness) -> (MonthView, NSWindow, Shown) {
        let month = harness.control.graphical.monthView
        let shown = Shown()
        month.popUpMenu = { menu, item, _, _ in shown.menus.append((menu, item)) }
        let window = Offscreen.window(holding: harness.control)
        window.makeFirstResponder(month)
        return (month, window, shown)
    }

    /// Space opens the menu of a focused month while the jump is allowed, as Space opens a
    /// focused pop-up button (#91).
    @Test func spaceOpensTheMenuWhileTheJumpIsAllowed() throws {
        let harness = Self.harness()
        let (month, window, shown) = Self.focused(harness)
        #expect(window.firstResponder === month)

        window.sendEvent(try Keys.down(Keys.spaceKey))
        #expect(shown.menus.count == 1 && shown.menus.first?.menu.items.first?.title == "January")

        harness.control.allowsMonthYearJump = false
        window.sendEvent(try Keys.down(Keys.spaceKey))
        #expect(shown.menus.count == 1)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17) && harness.receiver.actions == 0)
    }

    /// Among several days Space keeps adding or removing the focused day.
    @Test func spaceKeepsItsMeaningAmongSeveralDays() throws {
        let harness = Self.harness()
        harness.control.selectionKind = .multipleDates
        let (_, window, shown) = Self.focused(harness)
        let before = harness.control.selectedDates

        window.sendEvent(try Keys.down(Keys.spaceKey))

        #expect(shown.menus.isEmpty && harness.control.selectedDates != before)
    }
}
