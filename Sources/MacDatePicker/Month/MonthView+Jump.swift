import AppKit
import MacDatePickerKit

/// The jump to a month and year from the month title: the Mac form of the two wheels, one for
/// the month and one for the year, that the iOS calendar opens from its title. Each part of the
/// title is a pop-up button: a flat list, opened with the checked item over the part, as HIG ›
/// Pop-up buttons asks and `NSPopUpButton` opens (#86). Every word comes from Foundation.
extension MonthView {
    /// The part of the title a press or an element opens.
    enum JumpPart {
        case month
        case year
    }

    /// Where the month and the year of the title are drawn, and their words.
    struct JumpParts {
        let month: CGRect
        let year: CGRect
        let monthText: String
        let yearText: String
    }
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

    /// The month and the year of the title as they are drawn, or `nil` when Foundation's fields
    /// do not make the title again. Read when a press, a key or assistive technology needs them,
    /// never on a change, so it may format.
    var jumpParts: JumpParts? {
        guard
            let parts = MonthGrid.titleParts(of: model.displayedMonth, calendar: model.calendar, locale: model.locale),
            parts.title == grid.title
        else { return nil }
        let title = titleRect
        let text = grid.title as NSString
        func rect(_ range: NSRange) -> CGRect {
            let font = PickerStyle.Font.title
            let ends = [range.location, NSMaxRange(range)].map { offset(ofUTF16: $0, in: grid.title, font: font) }
            let minX = title.minX + (ends.min() ?? 0)
            return CGRect(x: minX, y: title.minY, width: abs(ends[1] - ends[0]), height: title.height)
        }
        return JumpParts(
            month: rect(parts.month), year: rect(parts.year), monthText: text.substring(with: parts.month),
            yearText: text.substring(with: parts.year))
    }

    /// The part of the title under a point: the part that holds it, or the nearer one, so the
    /// gap between them and the symbol each belong to a part.
    func jumpPart(at point: CGPoint) -> JumpPart {
        guard let parts = jumpParts else { return .month }
        func distance(_ rect: CGRect) -> CGFloat { max(rect.minX - point.x, point.x - rect.maxX, 0) }
        return distance(parts.year) < distance(parts.month) ? .year : .month
    }

    /// The months of the year shown that lie inside the allowed dates, the shown month checked.
    func monthMenu() -> NSMenu {
        let shown = model.displayedMonth
        let calendar = model.calendar
        let menu = NSMenu()
        for month in MonthYearJump.months(
            inYearOf: shown, allowed: model.allowed, calendar: calendar, locale: model.locale)
        {
            let isShown = calendar.isDate(month.start, equalTo: shown, toGranularity: .month)
            menu.addItem(item(month.label, jumpingTo: month.start, isShown: isShown))
        }
        return menu
    }

    /// The years around the year shown that hold an allowed date, the shown year checked.
    func yearMenu() -> NSMenu {
        let shown = model.displayedMonth
        let calendar = model.calendar
        let menu = NSMenu()
        for year in MonthYearJump.years(around: shown, allowed: model.allowed, calendar: calendar, locale: model.locale)
        {
            let isShown = calendar.isDate(year.start, equalTo: shown, toGranularity: .year)
            menu.addItem(item(year.label, jumpingTo: year, isShown: isShown))
        }
        return menu
    }

    /// One menu for a title whose parts Foundation does not give: the months, then the years in a
    /// submenu, opened under the title as a pull-down.
    func jumpMenu() -> NSMenu {
        let menu = monthMenu()
        let years = yearMenu()
        menu.addItem(.separator())
        let yearItem = NSMenuItem(
            title: years.items.first { $0.state == .on }?.title ?? "", action: nil, keyEquivalent: "")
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

    /// Opens the list of a part with its checked item over the part, as a pop-up button opens.
    func openJumpMenu(_ part: JumpPart = .month) {
        guard isEnabled else { return }
        guard let parts = jumpParts else {
            let rect = jumpRect
            return popUpMenu(jumpMenu(), nil, CGPoint(x: rect.minX, y: rect.maxY), self)
        }
        let menu = part == .month ? monthMenu() : yearMenu()
        let rect = part == .month ? parts.month : parts.year
        popUpMenu(menu, menu.items.first { $0.state == .on }, CGPoint(x: rect.minX, y: rect.maxY), self)
    }
}
