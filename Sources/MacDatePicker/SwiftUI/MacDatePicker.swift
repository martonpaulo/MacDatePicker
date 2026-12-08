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

/// The ranges SwiftUI's `MultiDatePicker` takes end before their upper bound: the latest allowed
/// date is the last instant before it.
extension Range<Date>: MacDatePickerRange {
    public var datePickerLimits: (earliest: Date?, latest: Date?) {
        (lowerBound, (..<upperBound).datePickerLimits.latest)
    }
}

extension PartialRangeUpTo<Date>: MacDatePickerRange {
    public var datePickerLimits: (earliest: Date?, latest: Date?) {
        (nil, Date(timeIntervalSinceReferenceDate: upperBound.timeIntervalSinceReferenceDate.nextDown))
    }
}

/// A date and time picker with the parameters of SwiftUI's `DatePicker`.
///
/// Replace `DatePicker` with `MacDatePicker` and keep the same arguments. The calendar, the locale,
/// the time zone and the enabled state come from the environment, as they do for `DatePicker`.
public struct MacDatePicker<Label: View>: View {
    /// The parts of a date the picker shows. The same type `DatePicker` takes.
    public typealias Components = DatePickerComponents

    private let host: MacDatePickerHost
    private let label: Label

    public var body: some View {
        LabeledContent {
            host
        } label: {
            label
        }
    }

    /// - Parameter range: The allowed dates, or `nil` for no limit.
    init(
        _ value: MacDatePickerValue, in range: (any MacDatePickerRange)? = nil,
        elements: NSDatePicker.ElementFlags = .yearMonthDay, label: Label
    ) {
        let limits = range?.datePickerLimits
        host = MacDatePickerHost(value: value, minDate: limits?.earliest, maxDate: limits?.latest, elements: elements)
        self.label = label
    }

    private init(date: MacDatePickerValue, in range: (any MacDatePickerRange)?, components: Components, label: Label) {
        self.init(date, in: range, elements: MacDatePickerHost.elements(for: components), label: label)
    }
}

// MARK: A label built by the caller

extension MacDatePicker {
    public init(
        selection: Binding<Date>,
        displayedComponents: Components = [.hourAndMinute, .date],
        @ViewBuilder label: () -> Label
    ) {
        self.init(date: .date(selection), in: nil, components: displayedComponents, label: label())
    }

    public init(
        selection: Binding<Date>,
        in range: some MacDatePickerRange,
        displayedComponents: Components = [.hourAndMinute, .date],
        @ViewBuilder label: () -> Label
    ) {
        self.init(date: .date(selection), in: range, components: displayedComponents, label: label())
    }
}

// MARK: The selections of the iOS controls, each an extension

extension MacDatePicker {
    /// A picker of a date that can be absent, as `UICalendarSelectionSingleDate`, in every style.
    /// `nil` selects no day in the month and shows dashes in the field, and Delete clears the
    /// date, as `MacDatePickerControl.selectedDate` describes.
    public init(
        selection: Binding<Date?>,
        displayedComponents: Components = [.hourAndMinute, .date],
        @ViewBuilder label: () -> Label
    ) {
        self.init(date: .optionalDate(selection), in: nil, components: displayedComponents, label: label())
    }

    /// A picker of a date that can be absent, inside a range of dates.
    public init(
        selection: Binding<Date?>,
        in range: some MacDatePickerRange,
        displayedComponents: Components = [.hourAndMinute, .date],
        @ViewBuilder label: () -> Label
    ) {
        self.init(date: .optionalDate(selection), in: range, components: displayedComponents, label: label())
    }

    /// A picker of a whole week, as `UICalendarSelectionWeekOfYear`. It shows the month in every
    /// style. The binding holds the week of the year and the year for that week, and a year,
    /// month and day name the week of that day.
    public init(weekOfYear: Binding<DateComponents>, @ViewBuilder label: () -> Label) {
        self.init(.weekOfYear(weekOfYear), label: label())
    }

    /// A picker of a whole week inside a range of dates.
    public init(
        weekOfYear: Binding<DateComponents>, in range: some MacDatePickerRange, @ViewBuilder label: () -> Label
    ) {
        self.init(.weekOfYear(weekOfYear), in: range, label: label())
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

    /// A picker whose label is a localized string resource, as `DatePicker` takes one.
    @_disfavoredOverload
    public init(
        _ titleResource: LocalizedStringResource, selection: Binding<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, displayedComponents: displayedComponents) { Text(titleResource) }
    }

    /// A picker inside a range of dates whose label is a localized string resource.
    @_disfavoredOverload
    public init(
        _ titleResource: LocalizedStringResource, selection: Binding<Date>, in range: some MacDatePickerRange,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(titleResource) }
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

    /// A picker of a date that can be absent, with a text label.
    public init(
        _ titleKey: LocalizedStringKey, selection: Binding<Date?>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, displayedComponents: displayedComponents) { Text(titleKey) }
    }

    /// A picker of a date that can be absent, inside a range of dates, with a text label.
    public init(
        _ titleKey: LocalizedStringKey, selection: Binding<Date?>, in range: some MacDatePickerRange,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(titleKey) }
    }

    /// A picker of a whole week, with a text label.
    public init(_ titleKey: LocalizedStringKey, weekOfYear: Binding<DateComponents>) {
        self.init(weekOfYear: weekOfYear) { Text(titleKey) }
    }

    /// A picker of a whole week inside a range of dates, with a text label.
    public init(
        _ titleKey: LocalizedStringKey, weekOfYear: Binding<DateComponents>, in range: some MacDatePickerRange
    ) {
        self.init(weekOfYear: weekOfYear, in: range) { Text(titleKey) }
    }
}
