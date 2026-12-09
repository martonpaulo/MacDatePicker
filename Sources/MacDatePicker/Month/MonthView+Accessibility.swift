import AppKit
import MacDatePickerKit

/// A button of the month view as assistive technology sees it: one day or one navigation control.
///
/// AppKit declares the element outside the main actor and calls it on the main thread.
nonisolated final class MonthAccessibilityButton: NSAccessibilityElement {
    nonisolated(unsafe) var press: (@MainActor () -> Void)?
    /// Clears the day, for the selected day of an optional date. `nil` offers no Delete action.
    nonisolated(unsafe) var delete: (@MainActor () -> Void)?

    override func accessibilityPerformPress() -> Bool {
        guard let press else { return false }
        MainActor.assumeIsolated { press() }
        return true
    }

    override func accessibilityPerformDelete() -> Bool {
        guard let delete else { return false }
        MainActor.assumeIsolated { delete() }
        return true
    }

    override func isAccessibilitySelectorAllowed(_ selector: Selector) -> Bool {
        if selector == #selector(accessibilityPerformDelete) { return delete != nil }
        return super.isAccessibilitySelectorAllowed(selector)
    }
}

extension MonthView {
    override func accessibilityLabel() -> String? { grid.title }

    override func accessibilityChildren() -> [Any]? {
        if accessibilityIsStale {
            rebuildAccessibility()
            accessibilityIsStale = false
        }
        return super.accessibilityChildren()
    }

    /// The days drawn as selected (#59).
    override func accessibilitySelectedChildren() -> [Any]? {
        (accessibilityChildren() as? [NSAccessibilityElement])?.filter { $0.isAccessibilitySelected() }
    }

    /// Rebuilds the accessibility children: three navigation buttons, then one button per day.
    private func rebuildAccessibility() {

        let formatter = DateFormatter()
        formatter.calendar = model.calendar
        formatter.locale = model.locale
        formatter.timeZone = model.calendar.timeZone
        formatter.dateStyle = .full
        // The word for today comes from Foundation, in the locale of the month. Relative
        // formatting compares with the system's clock, so the word is read from the present
        // instant and given to the day the month marks as today. A locale with no such word
        // gives the date again, and the label then has no word.
        let relative = DateFormatter()
        relative.calendar = model.calendar
        relative.locale = model.locale
        relative.timeZone = model.calendar.timeZone
        relative.dateStyle = .full
        relative.doesRelativeDateFormatting = true
        let present = Date.now
        let todayWord = relative.string(from: present)
        let hasTodayWord = todayWord != formatter.string(from: present)

        let months = MonthNavigation(displaying: model.displayedMonth, allowed: model.allowed, calendar: model.calendar)
        let navigation = MonthNavigationControl.allCases.map { control in
            let element = button(label: navigationLabel(control), rect: navigationRect(control)) { [weak self] in
                self?.navigate(control)
            }
            // The month an arrow leads to stays available, as its help.
            if control != .today { element.setAccessibilityHelp(navigationMonth(control)) }
            // An arrow with no month to go to is reported disabled (#59).
            switch control {
            case .previous: element.setAccessibilityEnabled(isEnabled && months.previous != nil)
            case .next: element.setAccessibilityEnabled(isEnabled && months.next != nil)
            case .today: element.setAccessibilityEnabled(isEnabled)
            }
            return element
        }
        let days = grid.days.indices.map { index in
            let day = grid.days[index]
            var label = formatter.string(from: day.date)
            if day.isToday, hasTodayWord { label = todayWord + ", " + label }
            if case let mark?? = marks[day.date], let words = mark.accessibilityLabel { label += ", " + words }
            let element = button(label: label, rect: dayRect(at: index)) { [weak self] in
                guard let self else { return }
                // A press is a click: a refused day or a disabled month changes nothing (#59).
                guard isEnabled, grid.days.indices.contains(index), grid.days[index].isSelectable else { return }
                // A press has no modifier key, so among several days it adds or removes the day.
                if model.extras.kind == .native { select(day.date...day.date) } else { press(dayAt: index, .toggle) }
            }
            if model.extras.kind == .optionalDate, day.rangePosition != nil {
                element.delete = { [weak self] in _ = self?.clearOptionalDate() }
            }
            element.setAccessibilityEnabled(day.isSelectable)
            element.setAccessibilitySelected(day.rangePosition != nil)
            return element
        }
        var children = navigation + days
        if model.jumps {
            // After the days, so a day keeps its place in the list: one pop-up button for the
            // month and one for the year (#86), or the whole title when it has no parts. Each
            // reports the area in which a press opens its list (#159).
            let parts = jumpParts
            let buttons: [(String, CGRect, JumpPart)] =
                parts.map { [($0.monthText, $0.monthArea, .month), ($0.yearText, $0.yearArea, .year)] }
                ?? [(grid.title, jumpRect, .month)]
            for (label, rect, part) in buttons {
                let element = button(label: label, rect: rect) { [weak self] in self?.openJumpMenu(part) }
                element.setAccessibilityRole(parts == nil ? .menuButton : .popUpButton)
                children.append(element)
            }
        }
        setAccessibilityChildren(children)
    }

    private func button(label: String, rect: CGRect, press: @escaping @MainActor () -> Void) -> MonthAccessibilityButton
    {
        let element = MonthAccessibilityButton()
        element.setAccessibilityRole(.button)
        element.setAccessibilityLabel(label)
        element.setAccessibilityParent(self)
        // The parent space has its origin at the bottom left; the view is flipped.
        element.setAccessibilityFrameInParentSpace(
            CGRect(x: rect.minX, y: bounds.height - rect.maxY, width: rect.width, height: rect.height))
        element.press = press
        return element
    }

    /// The two arrows are named in words, as UIKit names those of `UICalendarView` («Previous
    /// Month», «Next Month»): Foundation's named words for one month back and forward, «last
    /// month» and «next month» in English, so the package holds no word (#90). The button of the
    /// selected date is named by the date it leads to, as UIKit has no such button to follow.
    private func navigationLabel(_ control: MonthNavigationControl) -> String {
        let words = RelativeDateTimeFormatter()
        words.dateTimeStyle = .named
        words.calendar = model.calendar
        words.locale = model.locale
        switch control {
        case .previous: return words.localizedString(from: DateComponents(month: -1))
        case .next: return words.localizedString(from: DateComponents(month: 1))
        case .today: return navigationMonth(control)
        }
    }

    /// The month an arrow leads to, or the selected date's month, as its name and year.
    private func navigationMonth(_ control: MonthNavigationControl) -> String {
        let formatter = DateFormatter()
        formatter.calendar = model.calendar
        formatter.locale = model.locale
        formatter.timeZone = model.calendar.timeZone
        formatter.setLocalizedDateFormatFromTemplate("yMMMM")
        // The month before or after, whether or not its dates are allowed: the label names it.
        let months = MonthNavigation(displaying: model.displayedMonth, calendar: model.calendar)
        switch control {
        case .previous: return formatter.string(from: months.previous ?? months.displayed)
        case .next: return formatter.string(from: months.next ?? months.displayed)
        case .today: return formatter.string(from: model.selection?.lowerBound ?? model.today)
        }
    }
}
