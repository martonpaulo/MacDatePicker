import AppKit
import MacDatePickerKit

/// The jump to a month and year from the month title: the Mac form of the month and year wheels
/// that the iOS calendar opens from its title. It is a pop-up menu, as a Mac pop-up button opens:
/// the months of the year shown, then the years in a submenu. Every word comes from Foundation.
extension MonthView {
    /// The title text, at the leading end of the title row.
    var titleRect: CGRect {
        let width = width(of: grid.title, font: PickerStyle.Font.title)
        let leading = MonthMetrics.padding + MonthMetrics.titleInset
        return CGRect(
            x: isRightToLeft ? bounds.maxX - leading - width : leading, y: MonthMetrics.padding, width: width,
            height: MonthMetrics.headerHeight)
    }

    /// The title with its symbol: what a press takes to open the menu.
    var jumpRect: CGRect {
        let symbol = MonthMetrics.jumpSymbolGap + MonthMetrics.jumpSymbolWidth
        return titleRect.insetBy(dx: -symbol, dy: 0)
    }

    /// The menu of the months and years inside the allowed dates. It is made when the person opens
    /// it, never on a change, so it may format.
    func jumpMenu() -> NSMenu {
        let shown = model.displayedMonth
        let calendar = model.calendar
        let menu = NSMenu()
        for month in MonthYearJump.months(
            inYearOf: shown, allowed: model.allowed, calendar: calendar, locale: model.locale)
        {
            let isShown = calendar.isDate(month.start, equalTo: shown, toGranularity: .month)
            menu.addItem(item(month.label, jumpingTo: month.start, isShown: isShown))
        }
        let years = NSMenu()
        var shownYear = ""
        for year in MonthYearJump.years(around: shown, allowed: model.allowed, calendar: calendar, locale: model.locale)
        {
            let isShown = calendar.isDate(year.start, equalTo: shown, toGranularity: .year)
            if isShown { shownYear = year.label }
            years.addItem(item(year.label, jumpingTo: year, isShown: isShown))
        }
        menu.addItem(.separator())
        let yearItem = NSMenuItem(title: shownYear, action: nil, keyEquivalent: "")
        yearItem.submenu = years
        menu.addItem(yearItem)
        return menu
    }

    private func item(_ title: String, jumpingTo target: Any, isShown: Bool) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: #selector(jump(_:)), keyEquivalent: "")
        item.target = self
        item.representedObject = target
        item.state = isShown ? .on : .off
        return item
    }

    /// Shows the month or the year of a menu item. The selection stays, as with the arrows. A
    /// year keeps the month shown, or the nearest month that year has.
    @objc func jump(_ sender: NSMenuItem) {
        if let month = sender.representedObject as? Date {
            model.displayedMonth = month
        } else if let year = sender.representedObject as? MonthYearJump.Year {
            let shown = YearMonth(containing: model.displayedMonth, allowed: model.allowed, calendar: model.calendar)
            model.displayedMonth = shown.setting(year: year, allowed: model.allowed, calendar: model.calendar).start
        }
    }

    func openJumpMenu() {
        guard isEnabled else { return }
        let rect = jumpRect
        jumpMenu().popUp(positioning: nil, at: CGPoint(x: rect.minX, y: rect.maxY), in: self)
    }
}
