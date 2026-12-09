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

    /// Two flat lists, as two pop-up buttons: the months of the year, then the years (#86).
    @Test func theMonthAndTheYearAreEachAFlatList() {
        let month = Self.harness().control.graphical.monthView
        let months = month.monthMenu()
        let years = month.yearMenu()

        #expect(months.items.count == 12 && months.items.first?.title == "January")
        #expect(months.items.filter { $0.state == .on }.map(\.title) == ["December"])
        #expect(years.items.count == MonthYearJump.yearsEachSide * 2 + 1)
        #expect(years.items.filter { $0.state == .on }.map(\.title) == ["2026"])
        for item in months.items + years.items { #expect(!item.hasSubmenu && !item.isSeparatorItem) }
    }

    /// A press on the month opens the months, and a press on the year or its symbol the years,
    /// each with its checked item placed over its part, as `NSPopUpButton` opens.
    @Test func eachPartOpensItsListWithTheCheckedItemOverIt() throws {
        let harness = Self.harness()
        let month = harness.control.graphical.monthView
        var shown: [(titles: [String], item: String?, point: CGPoint)] = []
        month.popUpMenu = { menu, item, point, _ in shown.append((menu.items.map(\.title), item?.title, point)) }
        let parts = try #require(month.jumpParts)
        #expect(parts.monthText == "December" && parts.yearText == "2026")
        #expect(parts.month.maxX <= parts.year.minX && parts.month.minX == month.titleRect.minX)

        let window = Offscreen.window(holding: harness.control)
        for point in [
            CGPoint(x: parts.month.midX, y: parts.month.midY), CGPoint(x: parts.year.midX, y: parts.year.midY),
        ] {
            month.mouseDown(with: try Keys.mouse(.leftMouseDown, at: point, in: month))
        }
        // The symbol after the year opens the years.
        let title = month.titleRect
        month.mouseDown(with: try Keys.mouse(.leftMouseDown, at: CGPoint(x: title.maxX + 6, y: title.midY), in: month))
        _ = window

        #expect(shown.map(\.item) == ["December", "2026", "2026"])
        #expect(shown.first?.titles.count == 12 && shown.last?.titles.count == MonthYearJump.yearsEachSide * 2 + 1)
        #expect(shown.first?.point.x == parts.month.minX && shown[1].point.x == parts.year.minX)
    }

    @Test func choosingAMonthOrAYearShowsItAndKeepsTheSelection() throws {
        let harness = Self.harness()
        let month = harness.control.graphical.monthView

        try Self.perform("March", in: month.monthMenu())
        #expect(month.grid.title == "March 2026")

        try Self.perform("2031", in: month.yearMenu())
        #expect(month.grid.title == "March 2031")
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17))
        #expect(harness.receiver.actions == 0)
    }

    @Test func onlyMonthsAndYearsInsideTheLimitsAreOffered() throws {
        let harness = Self.harness()
        harness.control.minDate = Harness.date(2026, 10, 20)
        harness.control.maxDate = Harness.date(2027, 2, 10)
        let month = harness.control.graphical.monthView
        let menu = month.monthMenu()
        let years = month.yearMenu()

        #expect(menu.items.prefix { !$0.isSeparatorItem }.map(\.title) == ["October", "November", "December"])
        #expect(years.items.map(\.title) == ["2026", "2027"])

        // December does not exist inside the limits in 2027: the last allowed month is shown.
        try Self.perform("2027", in: years)
        #expect(month.grid.title == "February 2027")
    }

    @Test func aCalendarWithThirteenMonthsListsThemAll() {
        let month = Self.harness(locale: "he_IL", calendar: .hebrew).control.graphical.monthView
        #expect(month.monthMenu().items.count == 13)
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

    /// Each part of the title takes a press in an area of the size the Human Interface Guidelines
    /// recommend on macOS, inside the month and clear of its navigation controls, in titles with a
    /// short month or year too, such as the Marathi May and the first month of the Chinese
    /// calendar, and where the month stands between the era and the year, as in Turkish with the
    /// Japanese calendar ([#159](https://github.com/martonpaulo/MacDatePicker/issues/159)). A
    /// title cut for its row has no parts: the whole of it is one target
    /// ([#160](https://github.com/martonpaulo/MacDatePicker/issues/160)). The areas follow the
    /// text that is drawn, also with the short month name or without the era
    /// ([#161](https://github.com/martonpaulo/MacDatePicker/issues/161)).
    @Test(arguments: [Calendar.Identifier.gregorian, .japanese, .chinese, .persian, .buddhist])
    func eachPartOfTheTitleTakesAPressInARecommendedTarget(calendar: Calendar.Identifier) throws {
        let locales = [
            "en_US", "pt_BR", "de_DE", "ru_RU", "fi_FI", "ar", "ja_JP", "fr_FR", "he_IL", "fa_IR", "mr_IN", "km_KH",
            "my_MM", "gu_IN", "ne_NP", "hu_HU", "tr_TR", "lt_LT", "sk_SK",
        ]
        for locale in locales {
            let month = Self.harness(locale: locale, calendar: calendar).control.graphical.monthView
            let controls = MonthNavigationControl.allCases.map(month.navigationRect)
            for number in 1...12 {
                month.model.displayedMonth = Harness.date(2026, number, 15)
                let title = "\(locale) \(month.grid.title)"
                let parts = try #require(month.jumpParts ?? Self.whole(month.jumpRect, when: month.shownTitle))

                for area in [parts.monthArea, parts.yearArea] {
                    #expect(area.width >= 28 && area.height >= 28, "\(title) \(area.size)")
                    #expect(month.bounds.contains(area), "\(title)")
                    #expect(!controls.contains { $0.intersects(area) }, "\(title)")
                }
                guard month.jumpParts != nil else { continue }
                // A hundredth of a point of room: the edges are sums of text widths.
                let room = -0.01
                #expect(parts.monthArea.insetBy(dx: room, dy: 0).contains(parts.month), "\(title)")
                #expect(parts.yearArea.insetBy(dx: room, dy: 0).contains(parts.year), "\(title)")
                #expect(parts.monthArea.union(parts.yearArea) == month.jumpRect)
                #expect(month.jumpPart(at: CGPoint(x: parts.monthArea.midX, y: parts.monthArea.midY)) == .month)
                // Where the month stands inside the year's text, the middle of the year's area may be the month's.
                guard !parts.month.intersects(parts.year) else { continue }
                #expect(month.jumpPart(at: CGPoint(x: parts.yearArea.midX, y: parts.yearArea.midY)) == .year)
            }
        }
    }

    /// A cut title is one target, read here as both parts; any other title must have its parts.
    private static func whole(_ area: CGRect, when shown: MonthView.ShownTitle) -> MonthView.JumpParts? {
        guard shown.isCut else { return nil }
        return MonthView.JumpParts(
            month: area, year: area, monthArea: area, yearArea: area, monthText: shown.text, yearText: shown.text)
    }

    /// Assistive technology reads each pop-up button on the area its press takes: the Khmer
    /// December is a short word at the start of the title (#159).
    @Test func eachPopUpButtonReportsTheAreaItsPressTakes() throws {
        let month = Self.harness(locale: "km_KH").control.graphical.monthView
        let parts = try #require(month.jumpParts)
        let buttons = (month.accessibilityChildren() as? [NSAccessibilityElement] ?? []).suffix(2)
        let sizes = buttons.map { $0.accessibilityFrameInParentSpace().size }

        #expect(sizes == [parts.monthArea.size, parts.yearArea.size])
        for size in sizes { #expect(size.width >= 28 && size.height >= 28) }
    }

    @Test func assistiveTechnologyReadsTheMonthAndTheYearAsTwoPopUpButtonsAfterTheDays() throws {
        let month = Self.harness().control.graphical.monthView
        var shown: [String?] = []
        month.popUpMenu = { _, item, _, _ in shown.append(item?.title) }
        let children = month.accessibilityChildren() as? [NSAccessibilityElement] ?? []
        let buttons = children.suffix(2)

        #expect(children.count == MonthNavigationControl.allCases.count + MonthGrid.dayCount + 2)
        #expect(buttons.map { $0.accessibilityRole() } == [.popUpButton, .popUpButton])
        #expect(buttons.map { $0.accessibilityLabel() } == ["December", "2026"])
        for button in buttons { #expect(button.accessibilityPerformPress()) }
        #expect(shown == ["December", "2026"])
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

    /// The calendar a text style opens under its field is the graphical style's calendar, as the
    /// compact `UIDatePicker` opens the inline one, so it takes the jump too (#101).
    @Test func theCalendarOverlayOfATextStyleTakesTheJump() throws {
        let harness = Harness(.yearMonthDay)
        harness.control.datePickerStyle = .textField
        harness.control.presentsCalendarOverlay = true
        harness.control.allowsMonthYearJump = true
        let (window, _) = Keys.inWindow(harness)
        let month = try #require(harness.control.overlay.monthView)

        #expect(month.model.jumps)

        harness.control.allowsMonthYearJump = false
        #expect(!month.model.jumps)
        harness.control.allowsMonthYearJump = true
        #expect(month.model.jumps)
        #expect(window.firstResponder === harness.field)
    }

    @Test func withoutTheJumpTheCalendarOverlayHasNone() throws {
        let harness = Harness(.yearMonthDay)
        harness.control.datePickerStyle = .textField
        harness.control.presentsCalendarOverlay = true
        _ = Keys.inWindow(harness)

        #expect(try #require(harness.control.overlay.monthView).model.jumps == false)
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
