import SwiftUI

/// A picker of several separate days, with the parameters of SwiftUI's `MultiDatePicker`, which
/// macOS lacks.
///
/// It shows the month, where a click selects only that day, Command with a click adds or removes a
/// day, Shift with a click adds the days up to it, and Space or Return adds or removes the focused
/// day. Each day is the era, year, month and day of the calendar in the environment. A range takes
/// the forms `MultiDatePicker` takes: `a..<b`, `a...` and `..<b`.
nonisolated public struct MacMultiDatePicker<Label: View>: View {
    private let picker: MacDatePicker<Label>

    /// The month in every style, as `MultiDatePicker`, which has no style.
    @MainActor public var body: some View {
        MacDatePickerSystemBody(configuration: picker.configuration, look: .graphical)
    }

    public init(selection: Binding<Set<DateComponents>>, @ViewBuilder label: () -> Label) {
        picker = MacDatePicker(.dates(selection), label: label())
    }

    /// The one initializer the range overloads forward to; they are emitted into the app that
    /// calls them, as `MacDatePicker`'s are.
    @usableFromInline
    init(_ selection: Binding<Set<DateComponents>>, in bounds: any MacDatePickerRange, label: Label) {
        picker = MacDatePicker(.dates(selection), in: bounds, label: label)
    }

    @_alwaysEmitIntoClient
    public init(
        selection: Binding<Set<DateComponents>>, in bounds: Range<Date>, @ViewBuilder label: () -> Label
    ) {
        self.init(selection, in: bounds, label: label())
    }

    @_alwaysEmitIntoClient
    public init(
        selection: Binding<Set<DateComponents>>, in bounds: PartialRangeFrom<Date>, @ViewBuilder label: () -> Label
    ) {
        self.init(selection, in: bounds, label: label())
    }

    @_alwaysEmitIntoClient
    public init(
        selection: Binding<Set<DateComponents>>, in bounds: PartialRangeUpTo<Date>, @ViewBuilder label: () -> Label
    ) {
        self.init(selection, in: bounds, label: label())
    }
}

nonisolated extension MacMultiDatePicker where Label == Text {
    public init(_ titleKey: LocalizedStringKey, selection: Binding<Set<DateComponents>>) {
        self.init(selection: selection) { Text(titleKey) }
    }

    @_alwaysEmitIntoClient
    public init(
        _ titleKey: LocalizedStringKey, selection: Binding<Set<DateComponents>>, in bounds: Range<Date>
    ) {
        self.init(selection: selection, in: bounds) { Text(titleKey) }
    }

    @_alwaysEmitIntoClient
    public init(
        _ titleKey: LocalizedStringKey, selection: Binding<Set<DateComponents>>, in bounds: PartialRangeFrom<Date>
    ) {
        self.init(selection: selection, in: bounds) { Text(titleKey) }
    }

    @_alwaysEmitIntoClient
    public init(
        _ titleKey: LocalizedStringKey, selection: Binding<Set<DateComponents>>, in bounds: PartialRangeUpTo<Date>
    ) {
        self.init(selection: selection, in: bounds) { Text(titleKey) }
    }

    /// A picker of several days whose label is a localized string resource, as `MultiDatePicker`
    /// takes one ([#66](https://github.com/martonpaulo/MacDatePicker/issues/66)).
    @_disfavoredOverload
    public init(_ titleResource: LocalizedStringResource, selection: Binding<Set<DateComponents>>) {
        self.init(selection: selection) { Text(titleResource) }
    }

    /// A picker of several days inside a range, whose label is a localized string resource. The
    /// range takes every form `MultiDatePicker` takes: `a..<b`, `a...` and `..<b`.
    @_disfavoredOverload
    @_alwaysEmitIntoClient
    public init(
        _ titleResource: LocalizedStringResource, selection: Binding<Set<DateComponents>>,
        in bounds: Range<Date>
    ) {
        self.init(selection: selection, in: bounds) { Text(titleResource) }
    }

    /// A picker of several days inside a range, whose label is a localized string resource. The
    /// range takes every form `MultiDatePicker` takes: `a..<b`, `a...` and `..<b`.
    @_disfavoredOverload
    @_alwaysEmitIntoClient
    public init(
        _ titleResource: LocalizedStringResource, selection: Binding<Set<DateComponents>>,
        in bounds: PartialRangeFrom<Date>
    ) {
        self.init(selection: selection, in: bounds) { Text(titleResource) }
    }

    /// A picker of several days inside a range, whose label is a localized string resource. The
    /// range takes every form `MultiDatePicker` takes: `a..<b`, `a...` and `..<b`.
    @_disfavoredOverload
    @_alwaysEmitIntoClient
    public init(
        _ titleResource: LocalizedStringResource, selection: Binding<Set<DateComponents>>,
        in bounds: PartialRangeUpTo<Date>
    ) {
        self.init(selection: selection, in: bounds) { Text(titleResource) }
    }

    @_disfavoredOverload
    public init(_ title: some StringProtocol, selection: Binding<Set<DateComponents>>) {
        self.init(selection: selection) { Text(title) }
    }

    @_disfavoredOverload
    @_alwaysEmitIntoClient
    public init(
        _ title: some StringProtocol, selection: Binding<Set<DateComponents>>, in bounds: Range<Date>
    ) {
        self.init(selection: selection, in: bounds) { Text(title) }
    }

    @_disfavoredOverload
    @_alwaysEmitIntoClient
    public init(
        _ title: some StringProtocol, selection: Binding<Set<DateComponents>>, in bounds: PartialRangeFrom<Date>
    ) {
        self.init(selection: selection, in: bounds) { Text(title) }
    }

    @_disfavoredOverload
    @_alwaysEmitIntoClient
    public init(
        _ title: some StringProtocol, selection: Binding<Set<DateComponents>>, in bounds: PartialRangeUpTo<Date>
    ) {
        self.init(selection: selection, in: bounds) { Text(title) }
    }
}
