import AppKit
import MacDatePickerKit

/// A part of the text styles as assistive technology sees it: something to step up or down.
///
/// AppKit declares the element outside the main actor and calls it on the main thread.
nonisolated final class StepAccessibilityElement: NSAccessibilityElement {
    nonisolated(unsafe) var step: (@MainActor (DateFieldStep) -> Void)?

    override func accessibilityPerformIncrement() -> Bool { perform(.up) }
    override func accessibilityPerformDecrement() -> Bool { perform(.down) }

    private func perform(_ direction: DateFieldStep) -> Bool {
        guard let step else { return false }
        MainActor.assumeIsolated { step(direction) }
        return true
    }
}

extension DateFieldView {
    /// The whole date as the field shows it, or nothing while it holds no date.
    override func accessibilityValue() -> Any? { model.isEmpty ? nil : model.date }

    override func accessibilityValueDescription() -> String? { segments.segments.map(text(of:)).joined() }

    /// The Delete action clears a date that can be absent, as the Delete keys do.
    override func accessibilityPerformDelete() -> Bool {
        guard isAccessibilitySelectorAllowed(#selector(accessibilityPerformDelete)) else { return false }
        clear()
        return true
    }

    override func isAccessibilitySelectorAllowed(_ selector: Selector) -> Bool {
        if selector == #selector(accessibilityPerformDelete) { return isEnabled && model.canBeEmpty && !model.isEmpty }
        return super.isAccessibilitySelectorAllowed(selector)
    }

    override func accessibilityChildren() -> [Any]? {
        if accessibilityIsStale {
            rebuildAccessibility()
            accessibilityIsStale = false
        }
        return super.accessibilityChildren()
    }

    /// The selected segment, the same one the field marks and `selectedElement` reads.
    override func accessibilitySelectedChildren() -> [Any]? {
        (accessibilityChildren() as? [NSAccessibilityElement])?.filter { $0.isAccessibilitySelected() }
    }

    /// Rebuilds the children: one adjustable element per editable segment, in reading order. The
    /// native field is one block, in which a screen reader cannot tell the segments apart.
    private func rebuildAccessibility() {
        let rects = segmentRects()
        let selected = selectedPart
        var children: [StepAccessibilityElement] = []
        for (index, segment) in segments.segments.enumerated() {
            guard let part = segment.field else { continue }
            let element = StepAccessibilityElement()
            element.setAccessibilityRole(.incrementor)
            element.setAccessibilityLabel(label(of: part))
            element.setAccessibilityValue(text(of: segment))
            element.setAccessibilityParent(self)
            element.setAccessibilityEnabled(isEnabled)
            element.setAccessibilitySelected(part == selected)
            // The parent space has its origin at the bottom left; the view is flipped.
            let rect = rects[index]
            element.setAccessibilityFrameInParentSpace(
                CGRect(x: rect.minX, y: bounds.height - rect.maxY, width: rect.width, height: rect.height))
            element.step = { [weak self] step in
                self?.select(part)
                self?.step(step)
            }
            children.append(element)
        }
        setAccessibilityChildren(children)
    }

    /// The name of a segment, in words Foundation has: the unit's own name where one exists, the
    /// two symbols for AM and PM, and the calendar's name for the era.
    private func label(of part: DateFieldPart) -> String? {
        let unit: NSCalendar.Unit
        var one = DateComponents()
        switch part {
        // Foundation has no word for the weekday as a unit, and the day's name says what it is.
        case .weekday: return nil
        case .dayPeriod: return [model.calendar.amSymbol, model.calendar.pmSymbol].joined(separator: "/")
        case .era: return model.locale.localizedString(for: model.calendar.identifier)
        case .year: (unit, one.year) = (.year, 1)
        case .month: (unit, one.month) = (.month, 1)
        case .day: (unit, one.day) = (.day, 1)
        case .hour: (unit, one.hour) = (.hour, 1)
        case .minute: (unit, one.minute) = (.minute, 1)
        case .second: (unit, one.second) = (.second, 1)
        }
        let formatter = DateComponentsFormatter()
        formatter.calendar = model.calendar
        formatter.unitsStyle = .full
        formatter.allowedUnits = unit
        // «1 day» without its number is the unit's name.
        return formatter.string(from: one)?.filter { !$0.isNumber }.trimmingCharacters(in: .whitespaces)
    }
}
