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

    /// Rebuilds the accessibility children: three navigation buttons, then one button per day.
    private func rebuildAccessibility() {

        let formatter = DateFormatter()
        formatter.calendar = model.calendar
        formatter.locale = model.locale
        formatter.timeZone = model.calendar.timeZone
        formatter.dateStyle = .full

        let navigation = MonthNavigationControl.allCases.map { control in
            button(label: navigationLabel(control), rect: navigationRect(control)) { [weak self] in
                self?.navigate(control)
            }
        }
        let days = grid.days.indices.map { index in
            let day = grid.days[index]
            var label = formatter.string(from: day.date)
            if case let mark?? = marks[day.date], let words = mark.accessibilityLabel { label += ", " + words }
            let element = button(label: label, rect: dayRect(at: index)) { [weak self] in
                guard let self else { return }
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
            // After the days, so a day keeps its place in the list.
            let title = button(label: grid.title, rect: jumpRect) { [weak self] in self?.openJumpMenu() }
            title.setAccessibilityRole(.popUpButton)
            children.append(title)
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

    /// The navigation words come from the system's own strings where it has them.
    private func navigationLabel(_ control: MonthNavigationControl) -> String {
        let formatter = DateFormatter()
        formatter.calendar = model.calendar
        formatter.locale = model.locale
        formatter.timeZone = model.calendar.timeZone
        formatter.setLocalizedDateFormatFromTemplate("yMMMM")
        let offset: Int
        switch control {
        case .previous: offset = -1
        case .next: offset = 1
        case .today: return formatter.string(from: model.selection?.lowerBound ?? model.today)
        }
        let month = model.calendar.date(byAdding: .month, value: offset, to: model.displayedMonth)
        return formatter.string(from: month ?? model.displayedMonth)
    }
}
