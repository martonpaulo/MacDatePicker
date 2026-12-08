import AppKit
import MacDatePicker

/// The settings `NSDatePicker` and `MacDatePickerControl` share, under the same names, so one
/// closure gives both controls of a row the same settings. The compiler checks the parity here.
protocol DatePickerSettings: NSControl {
    var datePickerStyle: NSDatePicker.Style { get set }
    var datePickerMode: NSDatePicker.Mode { get set }
    var datePickerElements: NSDatePicker.ElementFlags { get set }
    var dateValue: Date { get set }
    var timeInterval: TimeInterval { get set }
    var minDate: Date? { get set }
    var maxDate: Date? { get set }
    var calendar: Calendar? { get set }
    var locale: Locale? { get set }
    var isBezeled: Bool { get set }
    var isBordered: Bool { get set }
    var drawsBackground: Bool { get set }
    var backgroundColor: NSColor { get set }
    var textColor: NSColor { get set }
    var presentsCalendarOverlay: Bool { get set }
}

extension NSDatePicker: DatePickerSettings {}
extension MacDatePickerControl: DatePickerSettings {}

/// Gives a control the settings both controls have.
typealias Configure = @MainActor (any DatePickerSettings) -> Void
/// Gives MacDatePicker's control a setting of its own.
typealias Extend = @MainActor (MacDatePickerControl) -> Void

/// The native control of a row, or MacDatePicker's, or none where the native control has no
/// such setting.
struct DemoPair<Cell> {
    var native: Cell?
    var mac: Cell?
}

/// Builds the AppKit controls of a row from the settings of the Debug menu.
struct AppKitCells {
    let settings: DemoSettings

    /// The elements SwiftUI's `DatePicker` shows by default, so the two forms of a row match.
    static let dateAndTime: NSDatePicker.ElementFlags = [.yearMonthDay, .hourMinute]

    private func prepared<Control: DatePickerSettings>(_ control: Control) -> Control {
        control.calendar = settings.calendar
        control.locale = settings.locale
        control.datePickerElements = Self.dateAndTime
        control.dateValue = DemoData.date
        return control
    }

    func native(_ configure: Configure = { _ in }) -> NSDatePicker {
        let control = prepared(NSDatePicker())
        configure(control)
        return control
    }

    func mac(
        _ configure: Configure = { _ in }, extend: Extend = { _ in }
    ) -> MacDatePickerControl {
        let control = prepared(MacDatePickerControl(frame: .zero))
        configure(control)
        extend(control)
        return control
    }

    /// Both controls with the same settings.
    func both(_ configure: Configure) -> DemoPair<NSView> {
        DemoPair(native: native(configure), mac: mac(configure))
    }

    /// MacDatePicker's control alone, for a capability the native control lacks.
    func macOnly(
        _ configure: Configure = { _ in }, extend: Extend
    ) -> DemoPair<NSView> {
        DemoPair(native: nil, mac: mac(configure, extend: extend))
    }

    /// Views one under the other, at the system's spacing.
    static func column(_ views: [NSView]) -> NSView {
        let stack = NSStackView(views: views)
        stack.orientation = .vertical
        stack.alignment = .leading
        return stack
    }

    static func line(_ views: [NSView]) -> NSView {
        NSStackView(views: views)
    }

    static func label(_ text: String, style: NSFont.TextStyle = .body, color: NSColor = .labelColor) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.font = .preferredFont(forTextStyle: style)
        label.textColor = color
        return label
    }
}

/// A push button that runs a closure.
final class DemoButton: NSButton {
    var handler: () -> Void = {}

    convenience init(_ title: String, handler: @escaping () -> Void) {
        self.init(title: title, target: nil, action: nil)
        self.handler = handler
        target = self
        action = #selector(run)
    }

    @objc private func run() { handler() }
}

extension AppKitCells {
    /// The month alone, in the graphical style.
    static func graphicalDate(_ control: any DatePickerSettings) {
        control.datePickerStyle = .clockAndCalendar
        control.datePickerElements = .yearMonthDay
    }

    static func field(_ control: any DatePickerSettings) {
        control.datePickerStyle = .textField
    }
}
