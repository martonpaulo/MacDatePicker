import SwiftUI

/// A picker of several separate days, with the parameters of SwiftUI's `MultiDatePicker`, which
/// macOS lacks.
///
/// It shows the month, where a click selects only that day, Command with a click adds or removes a
/// day, Shift with a click adds the days up to it, and Space or Return adds or removes the focused
/// day. Each day is the era, year, month and day of the calendar in the environment. A range takes
/// every form `MultiDatePicker` takes (`a..<b`, `a...` and `..<b`), and the closed forms too.
nonisolated public struct MacMultiDatePicker<Label: View>: View {
    private let picker: MacDatePicker<Label>

    /// The month in every style, as `MultiDatePicker`, which has no style.
    @MainActor public var body: some View {
        MacDatePickerSystemBody(configuration: picker.configuration, look: .graphical)
    }

    public init(selection: Binding<Set<DateComponents>>, @ViewBuilder label: () -> Label) {
        picker = MacDatePicker(.dates(selection), label: label())
    }

    public init(
        selection: Binding<Set<DateComponents>>, in bounds: some MacDatePickerRange, @ViewBuilder label: () -> Label
    ) {
        picker = MacDatePicker(.dates(selection), in: bounds, label: label())
    }
}

nonisolated extension MacMultiDatePicker where Label == Text {
    public init(_ titleKey: LocalizedStringKey, selection: Binding<Set<DateComponents>>) {
        self.init(selection: selection) { Text(titleKey) }
    }

    public init(
        _ titleKey: LocalizedStringKey, selection: Binding<Set<DateComponents>>, in bounds: some MacDatePickerRange
    ) {
        self.init(selection: selection, in: bounds) { Text(titleKey) }
    }

    @_disfavoredOverload
    public init(_ title: some StringProtocol, selection: Binding<Set<DateComponents>>) {
        self.init(selection: selection) { Text(title) }
    }

    @_disfavoredOverload
    public init(
        _ title: some StringProtocol, selection: Binding<Set<DateComponents>>, in bounds: some MacDatePickerRange
    ) {
        self.init(selection: selection, in: bounds) { Text(title) }
    }
}
