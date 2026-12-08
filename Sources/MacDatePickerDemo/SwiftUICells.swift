import MacDatePicker
import SwiftUI

/// Holds the value a SwiftUI picker binds to.
struct DemoState<Value, Content: View>: View {
    @State var value: Value
    @ViewBuilder let content: (Binding<Value>) -> Content

    var body: some View { content($value) }
}

/// Builds the SwiftUI pickers of a row from the settings of the Debug menu.
struct SwiftUICells {
    let settings: DemoSettings

    /// A view with the locale, the calendar and the layout direction of the Debug menu. The row
    /// names the picker, so its own label is hidden.
    func cell(_ view: some View) -> AnyView {
        AnyView(
            view.labelsHidden()
                .environment(\.locale, settings.locale)
                .environment(\.calendar, settings.calendar)
                .environment(\.layoutDirection, settings.swiftUIDirection)
                .fixedSize())
    }

    private func cell<Value>(_ value: Value, _ content: @escaping (Binding<Value>) -> some View) -> AnyView {
        cell(DemoState(value: value, content: content))
    }

    static var label: Text { Text(verbatim: DemoText.Control.pickerLabel) }

    /// What SwiftUI's `DatePicker` shows by default.
    static let dateAndTime: DatePickerComponents = [.date, .hourAndMinute]

    private func macPicker(
        _ selection: Binding<Date>, _ components: DatePickerComponents, _ range: ClosedRange<Date>?
    ) -> MacDatePicker<Text> {
        guard let range else {
            return MacDatePicker(selection: selection, displayedComponents: components) { Self.label }
        }
        return MacDatePicker(selection: selection, in: range, displayedComponents: components) { Self.label }
    }

    private func nativePicker(
        _ selection: Binding<Date>, _ components: DatePickerComponents, _ range: ClosedRange<Date>?
    ) -> DatePicker<Text> {
        guard let range else {
            return DatePicker(selection: selection, displayedComponents: components) { Self.label }
        }
        return DatePicker(selection: selection, in: range, displayedComponents: components) { Self.label }
    }

    /// `DatePicker` and `MacDatePicker` on a date, each as the closure of its side styles it.
    func both(
        _ components: DatePickerComponents = SwiftUICells.dateAndTime, in range: ClosedRange<Date>? = nil,
        native: @escaping (DatePicker<Text>) -> some View, mac: @escaping (MacDatePicker<Text>) -> some View
    ) -> DemoPair<AnyView> {
        DemoPair(
            native: cell(DemoData.date) { native(nativePicker($0, components, range)) },
            mac: cell(DemoData.date) { mac(macPicker($0, components, range)) })
    }

    /// `MacDatePicker` alone on a date, for a capability `DatePicker` lacks.
    func macOnly(
        _ components: DatePickerComponents = SwiftUICells.dateAndTime,
        _ mac: @escaping (MacDatePicker<Text>) -> some View
    ) -> DemoPair<AnyView> {
        DemoPair(native: nil, mac: cell(DemoData.date) { mac(macPicker($0, components, nil)) })
    }

    /// A picker of MacDatePicker's own on another value than a date.
    func macOnly<Value>(value: Value, _ content: @escaping (Binding<Value>) -> some View) -> DemoPair<AnyView> {
        DemoPair(native: nil, mac: cell(value, content))
    }
}
