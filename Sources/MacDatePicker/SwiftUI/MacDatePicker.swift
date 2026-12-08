import AppKit
import SwiftUI

/// A range of dates that `MacDatePicker` takes after `in:`, as `DatePicker` takes `a...b`, `a...`
/// and `...b`.
public protocol MacDatePickerRange {
    /// The earliest and the latest allowed date. `nil` sets no limit on that side.
    var datePickerLimits: (earliest: Date?, latest: Date?) { get }
}

extension ClosedRange<Date>: MacDatePickerRange {
    public var datePickerLimits: (earliest: Date?, latest: Date?) { (lowerBound, upperBound) }
}

extension PartialRangeFrom<Date>: MacDatePickerRange {
    public var datePickerLimits: (earliest: Date?, latest: Date?) { (lowerBound, nil) }
}

extension PartialRangeThrough<Date>: MacDatePickerRange {
    public var datePickerLimits: (earliest: Date?, latest: Date?) { (nil, upperBound) }
}

/// A date and time picker with the parameters of SwiftUI's `DatePicker`.
///
/// Replace `DatePicker` with `MacDatePicker` and keep the same arguments. The calendar, the locale,
/// the time zone and the enabled state come from the environment, as they do for `DatePicker`.
public struct MacDatePicker<Label: View>: View {
    /// The parts of a date the picker shows. The same type `DatePicker` takes.
    public typealias Components = DatePickerComponents

    private let selection: Binding<Date>
    private let minDate: Date?
    private let maxDate: Date?
    private let components: Components
    private let label: Label

    public var body: some View {
        LabeledContent {
            Representable(selection: selection, minDate: minDate, maxDate: maxDate, components: components)
        } label: {
            label
        }
    }

    private init(
        selection: Binding<Date>, minDate: Date?, maxDate: Date?, components: Components, label: Label
    ) {
        self.selection = selection
        self.minDate = minDate
        self.maxDate = maxDate
        self.components = components
        self.label = label
    }
}

// MARK: A label built by the caller

extension MacDatePicker {
    public init(
        selection: Binding<Date>,
        displayedComponents: Components = [.hourAndMinute, .date],
        @ViewBuilder label: () -> Label
    ) {
        self.init(selection: selection, minDate: nil, maxDate: nil, components: displayedComponents, label: label())
    }

    public init(
        selection: Binding<Date>,
        in range: some MacDatePickerRange,
        displayedComponents: Components = [.hourAndMinute, .date],
        @ViewBuilder label: () -> Label
    ) {
        let limits = range.datePickerLimits
        self.init(
            selection: selection, minDate: limits.earliest, maxDate: limits.latest,
            components: displayedComponents, label: label())
    }
}

// MARK: A text label

extension MacDatePicker where Label == Text {
    public init(
        _ titleKey: LocalizedStringKey, selection: Binding<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, displayedComponents: displayedComponents) { Text(titleKey) }
    }

    public init(
        _ titleKey: LocalizedStringKey, selection: Binding<Date>, in range: some MacDatePickerRange,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(titleKey) }
    }

    @_disfavoredOverload
    public init(
        _ title: some StringProtocol, selection: Binding<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, displayedComponents: displayedComponents) { Text(title) }
    }

    @_disfavoredOverload
    public init(
        _ title: some StringProtocol, selection: Binding<Date>, in range: some MacDatePickerRange,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(title) }
    }
}
