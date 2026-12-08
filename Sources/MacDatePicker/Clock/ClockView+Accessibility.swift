import AppKit
import MacDatePickerKit

extension ClockView {
    /// The clock is one adjustable element: its value is the time, and the increment and decrement
    /// actions step the active hand. The value is formatted when asked for, never on a change.
    override func accessibilityValue() -> Any? {
        let formatter = DateFormatter()
        formatter.calendar = model.calendar
        formatter.locale = model.locale
        formatter.timeZone = model.calendar.timeZone
        formatter.dateStyle = .none
        formatter.timeStyle = model.showsSeconds ? .medium : .short
        return formatter.string(from: model.date)
    }

    override func accessibilityPerformIncrement() -> Bool {
        step(by: 1)
        return isEnabled
    }

    override func accessibilityPerformDecrement() -> Bool {
        step(by: -1)
        return isEnabled
    }
}
