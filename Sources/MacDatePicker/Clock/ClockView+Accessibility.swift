import AppKit
import MacDatePickerKit

/// A part of the clock as assistive technology sees it: a hand to step, or the half of the day to
/// switch. Its value is read when asked for, so it follows the time with no rebuild.
///
/// AppKit declares the element outside the main actor and calls it on the main thread.
nonisolated final class ClockAccessibilityElement: PickerPartElement {
    nonisolated(unsafe) var value: (@MainActor () -> String)?
    /// Moves the part by a number of its units. `nil` offers no increment or decrement.
    nonisolated(unsafe) var step: (@MainActor (Int) -> Void)?
    /// `nil` offers no press.
    nonisolated(unsafe) var press: (@MainActor () -> Void)?

    override func accessibilityValue() -> Any? {
        guard let value else { return nil }
        return MainActor.assumeIsolated { value() }
    }

    override func accessibilityPerformIncrement() -> Bool { perform(by: 1) }
    override func accessibilityPerformDecrement() -> Bool { perform(by: -1) }

    override func accessibilityPerformPress() -> Bool {
        guard let press else { return false }
        MainActor.assumeIsolated { press() }
        return true
    }

    private func perform(by amount: Int) -> Bool {
        guard let step else { return false }
        MainActor.assumeIsolated { step(amount) }
        return true
    }
}

extension ClockView {
    /// The clock is a group whose value is the time. Its children are the hour and the minute,
    /// each adjustable, then the half of the day, a button that switches it: the hour, minute and
    /// AM/PM wheels of the iOS time picker (#59). With seconds shown, an adjustable second comes
    /// after the minute, as the field's seconds segment does (#168). The value is formatted when
    /// asked for.
    override func accessibilityValue() -> Any? {
        let formatter = timeFormatter()
        formatter.timeStyle = model.showsSeconds ? .medium : .short
        return formatter.string(from: model.date)
    }

    override func accessibilityChildren() -> [Any]? {
        if accessibilityParts.isEmpty { accessibilityParts = makeAccessibilityParts() }
        // The parent space has its origin at the bottom left; the view is flipped.
        let period = dayPeriodRect
        let periodFrame = CGRect(
            x: period.minX, y: bounds.height - period.maxY, width: period.width, height: period.height)
        let frames = Array(repeating: bounds, count: accessibilityParts.count - 1) + [periodFrame]
        for (part, frame) in zip(accessibilityParts, frames) {
            part.setAccessibilityFrameInParentSpace(frame)
        }
        return accessibilityParts
    }

    private func makeAccessibilityParts() -> [ClockAccessibilityElement] {
        var calendar = model.calendar
        calendar.locale = model.locale
        let hourName = DateComponentsFormatter.name(of: .hour, one: DateComponents(hour: 1), calendar: calendar)
        let minuteName = DateComponentsFormatter.name(of: .minute, one: DateComponents(minute: 1), calendar: calendar)
        let hour = part(.incrementor, label: hourName)
        hour.value = { [weak self] in self?.hourText ?? "" }
        hour.step = { [weak self] amount in self?.step(.hour, by: amount) }
        let minute = part(.incrementor, label: minuteName)
        minute.value = { [weak self] in self?.minuteText ?? "" }
        minute.step = { [weak self] amount in self?.step(.minute, by: amount) }
        let period = part(.button, label: [calendar.amSymbol, calendar.pmSymbol].joined(separator: "/"))
        period.value = { [weak self] in self?.face.dayPeriodSymbol ?? "" }
        period.press = { [weak self] in self?.toggleDayPeriod() }
        guard model.showsSeconds else { return [hour, minute, period] }
        let secondName = DateComponentsFormatter.name(of: .second, one: DateComponents(second: 1), calendar: calendar)
        let second = part(.incrementor, label: secondName)
        second.value = { [weak self] in self?.text(of: "ss") ?? "" }
        second.step = { [weak self] amount in self?.stepSeconds(by: amount) }
        return [hour, minute, second, period]
    }

    private func part(_ role: NSAccessibility.Role, label: String?) -> ClockAccessibilityElement {
        let element = ClockAccessibilityElement()
        element.setAccessibilityRole(role)
        element.setAccessibilityLabel(label)
        element.setAccessibilityParent(self)
        return element
    }

    /// Steps one hand, which becomes the active hand, as the arrow keys choose it.
    private func step(_ hand: Hand, by amount: Int) {
        activeHand = hand
        step(by: amount)
    }

    /// The hour as the face writes it, in the locale's digits.
    private var hourText: String {
        face.hourNumerals[model.calendar.component(.hour, from: model.date) % ClockFace.hourCount]
    }

    private var minuteText: String { text(of: "mm") }

    /// One part of the time in the locale's digits, such as the minute for `mm`.
    private func text(of format: String) -> String {
        let formatter = timeFormatter()
        formatter.dateFormat = format
        return formatter.string(from: model.date)
    }

    private func timeFormatter() -> DateFormatter {
        let formatter = DateFormatter()
        formatter.calendar = model.calendar
        formatter.locale = model.locale
        formatter.timeZone = model.calendar.timeZone
        formatter.dateStyle = .none
        return formatter
    }
}
