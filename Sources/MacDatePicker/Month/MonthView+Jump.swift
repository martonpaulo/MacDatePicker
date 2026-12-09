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

    /// Where the month and the year of the title are drawn, the area in which a press opens the
    /// list of each, and their words.
    struct JumpParts {
        let month: CGRect
        let year: CGRect
        let monthArea: CGRect
        let yearArea: CGRect
        let monthText: String
        let yearText: String
    }
    /// The title as it is drawn: the first form that fits between the leading edge and the
    /// navigation controls, from the month in full, to the locale's short month name, to that
    /// without the era; a title with no form that fits is the narrowest one cut with an ellipsis.
    /// The font is the same in each (#160, #161).
    struct ShownTitle: Equatable {
        let text: String
        let form: MonthGrid.TitleForm
        /// Whether the text is the form cut with an ellipsis.
        var isCut = false
    }

    /// The room of the title's text: from where it starts to the navigation controls, less the
    /// room of the menu symbol, which is kept with the jump off too, so the jump changes no title.
    private var titleRoom: CGFloat {
        let symbol = MonthMetrics.jumpSymbolGap + MonthMetrics.jumpSymbolWidth
        let controls = CGFloat(MonthNavigationControl.allCases.count) * MonthMetrics.navigationButton
        return bounds.width - MonthMetrics.padding * 2 - MonthMetrics.titleInset - symbol - controls
    }

    /// Fitted once for a title and a room; the full title, the common case, formats nothing.
    var shownTitle: ShownTitle {
        let room = titleRoom
        if let fittedTitle, fittedTitle.full == grid.title, fittedTitle.room == room { return fittedTitle.shown }
        let shown = fit(grid.title, into: room)
        fittedTitle = (grid.title, room, shown)
        return shown
    }

    private func titleParts(_ form: MonthGrid.TitleForm) -> (title: String, month: NSRange, year: NSRange)? {
        MonthGrid.titleParts(of: model.displayedMonth, calendar: model.calendar, locale: model.locale, form: form)
    }

    private func fit(_ full: String, into room: CGFloat) -> ShownTitle {
        let font = PickerStyle.Font.title
        if width(of: full, font: font) <= room { return ShownTitle(text: full, form: .full) }
        var narrowest = ShownTitle(text: full, form: .full)
        for form in [MonthGrid.TitleForm.shortMonth, .shortMonthWithoutEra] {
            guard let text = titleParts(form)?.title else { continue }
            narrowest = ShownTitle(text: text, form: form)
            if width(of: text, font: font) <= room { return narrowest }
        }
        // The longest start of the narrowest form that fits with the ellipsis after it.
        let characters = Array(narrowest.text)
        func cut(_ count: Int) -> String {
            String(characters.prefix(count)).trimmingCharacters(in: .whitespaces) + Self.ellipsis
        }
        var fitting = 0
        var tooLong = characters.count
        while tooLong - fitting > 1 {
            let middle = (fitting + tooLong) / 2
            if width(of: cut(middle), font: font) <= room { fitting = middle } else { tooLong = middle }
        }
        return ShownTitle(text: cut(fitting), form: narrowest.form, isCut: true)
    }

    private static let ellipsis = "\u{2026}"

    /// The title text, at the leading end of the title row.
    var titleRect: CGRect {
        let width = width(of: shownTitle.text, font: PickerStyle.Font.title)
        let leading = MonthMetrics.padding + MonthMetrics.titleInset
        return CGRect(
            x: isRightToLeft ? bounds.maxX - leading - width : leading, y: MonthMetrics.padding, width: width,
            height: MonthMetrics.headerHeight)
    }

    /// The title with the room of its symbol at each end, as tall as the navigation controls of
    /// the same row: the recommended target, so taller than the header (#159).
    private var titlePressRect: CGRect {
        let symbol = MonthMetrics.jumpSymbolGap + MonthMetrics.jumpSymbolWidth
        return titleRect.insetBy(dx: -symbol, dy: (MonthMetrics.headerHeight - MonthMetrics.navigationButton) / 2)
    }

    /// What a press takes to open the menu: the areas of the two parts, or the title with its
    /// symbol when it has no parts.
    var jumpRect: CGRect {
        jumpParts.map { $0.monthArea.union($0.yearArea) } ?? titlePressRect
    }

    /// The press area of the title, split where the two parts meet, each side at least as wide as
    /// the recommended target: a short month or year at an end of the title grows outward, up to
    /// the edge of the month or the navigation controls. Nothing is drawn differently (#159).
    private func pressAreas(meetingAt middle: CGFloat) -> (lower: CGRect, upper: CGRect) {
        let press = titlePressRect
        let side = MonthMetrics.navigationButton
        let controls = MonthNavigationControl.allCases.map(navigationRect)
        let lowerLimit = isRightToLeft ? controls.map(\.maxX).max() ?? bounds.minX : bounds.minX
        let upperLimit = isRightToLeft ? bounds.maxX : controls.map(\.minX).min() ?? bounds.maxX
        let minX = min(press.minX, max(middle - side, lowerLimit))
        let maxX = max(press.maxX, min(middle + side, upperLimit))
        return (
            CGRect(x: minX, y: press.minY, width: middle - minX, height: press.height),
            CGRect(x: middle, y: press.minY, width: maxX - middle, height: press.height)
        )
    }

    /// The month and the year of the title as they are drawn, or `nil` when Foundation's fields
    /// do not make the title again or the title is cut. Read when a press, a key or assistive
    /// technology needs them, never on a change, so it may format. The words are those of the
    /// full title, with its era, whichever form is drawn (#160, #161).
    var jumpParts: JumpParts? {
        let shown = shownTitle
        guard
            !shown.isCut, let full = titleParts(.full), full.title == grid.title,
            let parts = shown.form == .full ? full : titleParts(shown.form), parts.title == shown.text
        else { return nil }
        let title = titleRect
        let text = full.title as NSString
        func rect(_ range: NSRange) -> CGRect {
            let font = PickerStyle.Font.title
            let ends = [range.location, NSMaxRange(range)].map { offset(ofUTF16: $0, in: shown.text, font: font) }
            let minX = title.minX + (ends.min() ?? 0)
            return CGRect(x: minX, y: title.minY, width: abs(ends[1] - ends[0]), height: title.height)
        }
        let month = rect(parts.month)
        let year = rect(parts.year)
        let areas: (month: CGRect, year: CGRect)
        if month.intersects(year) {
            // One part stands inside the other, as the month between the era and the year of the
            // Japanese calendar: the outer part takes the whole press area, the inner one its text.
            let press = titlePressRect
            let monthIsInner = month.width <= year.width
            let inner = innerArea(around: monthIsInner ? month : year, in: press)
            areas = monthIsInner ? (inner, press) : (press, inner)
        } else {
            // Each part takes the press area up to the middle of the gap between the two, so the
            // gap and the room of the symbol at each end belong to the nearer part (#159).
            let monthIsFirst = month.minX < year.minX
            let middle = monthIsFirst ? (month.maxX + year.minX) / 2 : (year.maxX + month.minX) / 2
            let sides = pressAreas(meetingAt: middle)
            areas = monthIsFirst ? (sides.lower, sides.upper) : (sides.upper, sides.lower)
        }
        return JumpParts(
            month: month, year: year, monthArea: areas.month, yearArea: areas.year,
            monthText: text.substring(with: full.month), yearText: text.substring(with: full.year))
    }

    /// The area of a part whose text stands inside the other part's: its text, as wide as the
    /// recommended target at least, inside the press area.
    private func innerArea(around text: CGRect, in press: CGRect) -> CGRect {
        let width = min(max(text.width, MonthMetrics.navigationButton), press.width)
        let minX = min(max(text.midX - width / 2, press.minX), press.maxX - width)
        return CGRect(x: minX, y: press.minY, width: width, height: press.height)
    }

    /// The part of the title under a point of the press area: the one whose area holds it, and
    /// the inner part where one area holds the other.
    func jumpPart(at point: CGPoint) -> JumpPart {
        guard let parts = jumpParts else { return .month }
        let inMonth = parts.monthArea.contains(point)
        guard inMonth == parts.yearArea.contains(point) else { return inMonth ? .month : .year }
        return parts.monthArea.width <= parts.yearArea.width ? .month : .year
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
