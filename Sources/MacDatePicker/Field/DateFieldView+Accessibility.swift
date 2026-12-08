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
    override func accessibilityValue() -> Any? { source.accessibilityValue }

    /// The text of the field, or nothing while it holds no date: the dashes are no value (#59).
    override func accessibilityValueDescription() -> String? {
        source.isEmpty ? nil : source.segments.map(text(of:)).joined()
    }

    /// The Delete action clears a date that can be absent, as the Delete keys do.
    override func accessibilityPerformDelete() -> Bool {
        guard isAccessibilitySelectorAllowed(#selector(accessibilityPerformDelete)) else { return false }
        clear()
        return true
    }

    override func isAccessibilitySelectorAllowed(_ selector: Selector) -> Bool {
        if selector == #selector(accessibilityPerformDelete) {
            return isEnabled && source.canBeEmpty && !source.isEmpty
        }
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
        for (index, segment) in source.segments.enumerated() {
            guard let part = segment.field else { continue }
            let element = StepAccessibilityElement()
            element.setAccessibilityRole(.incrementor)
            element.setAccessibilityLabel(source.label(of: part))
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
}
