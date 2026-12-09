import AppKit
import SwiftUI

/// The limits of a range of dates. Internal: the public initializers take each range type that
/// `DatePicker` or `MultiDatePicker` takes by its own overload, as they do, so the package adds no
/// public member to Swift's range types
/// ([#99](https://github.com/martonpaulo/MacDatePicker/issues/99)).
///
/// Each of those overloads is emitted into the app that calls it (`@_alwaysEmitIntoClient`), as
/// SwiftUI does for its own: an app pays only for the overloads it uses, which keeps the package
/// under its size budget. So the protocol, the one initializer they forward to and the value they
/// build are `@usableFromInline`, which keeps them out of the public API.
@usableFromInline
nonisolated protocol MacDatePickerRange {
    /// The earliest and the latest allowed date. `nil` sets no limit on that side.
    var datePickerLimits: (earliest: Date?, latest: Date?) { get }
}

/// `DatePicker` takes `a...b`, `a...` and `...b`.
nonisolated extension ClosedRange<Date>: MacDatePickerRange {
    @usableFromInline var datePickerLimits: (earliest: Date?, latest: Date?) { (lowerBound, upperBound) }
}

nonisolated extension PartialRangeFrom<Date>: MacDatePickerRange {
    @usableFromInline var datePickerLimits: (earliest: Date?, latest: Date?) { (lowerBound, nil) }
}

nonisolated extension PartialRangeThrough<Date>: MacDatePickerRange {
    @usableFromInline var datePickerLimits: (earliest: Date?, latest: Date?) { (nil, upperBound) }
}

/// `MultiDatePicker` takes `a..<b`, `a...` and `..<b`, which end before their upper bound: the
/// latest allowed date is the last instant before it.
nonisolated extension Range<Date>: MacDatePickerRange {
    @usableFromInline var datePickerLimits: (earliest: Date?, latest: Date?) {
        (lowerBound, (..<upperBound).datePickerLimits.latest)
    }
}

nonisolated extension PartialRangeUpTo<Date>: MacDatePickerRange {
    @usableFromInline var datePickerLimits: (earliest: Date?, latest: Date?) {
        (nil, Date(timeIntervalSinceReferenceDate: upperBound.timeIntervalSinceReferenceDate.nextDown))
    }
}

/// A date and time picker with the parameters of SwiftUI's `DatePicker`.
///
/// Replace `DatePicker` with `MacDatePicker` and keep the same arguments. The calendar, the locale,
/// the time zone and the enabled state come from the environment, as they do for `DatePicker`.
/// The picker is nonisolated, as `DatePicker` is, so code outside the main actor builds one; only
/// its body runs on the main actor.
nonisolated public struct MacDatePicker<Label: View>: View {
    /// The parts of a date the picker shows. The same type `DatePicker` takes.
    public typealias Components = DatePickerComponents

    /// What the style of the environment builds the picker from.
    let configuration: MacDatePickerStyleConfiguration
    @Environment(\.macDatePickerStyle) private var style

    @MainActor public var body: some View { Self.body(in: style, configuration) }

    /// The view a style makes, whatever its type.
    @MainActor private static func body(
        in style: some MacDatePickerStyle, _ configuration: MacDatePickerStyleConfiguration
    ) -> AnyView {
        AnyView(style.makeBody(configuration: configuration))
    }

    /// - Parameter range: The allowed dates, or `nil` for no limit.
    ///
    /// Every public initializer calls it, so it stays one function: inlined, it was copied into
    /// each of them, about 10 KB of an app (#122).
    @usableFromInline
    @inline(never)
    init(
        _ value: MacDatePickerValue, in range: (any MacDatePickerRange)? = nil, components: Components = .date,
        label: Label
    ) {
        configuration = MacDatePickerStyleConfiguration(
            label: label, value: value, range: range, components: components)
    }
}

// MARK: A label built by the caller

nonisolated extension MacDatePicker {
    /// A picker of a date with a label the app builds, as `DatePicker.init(selection:displayedComponents:label:)`.
    /// - Parameters:
    ///   - selection: The date the picker shows and changes.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    ///   - label: A view that says what the date is for.
    public init(
        selection: Binding<Date>,
        displayedComponents: Components = [.hourAndMinute, .date],
        @ViewBuilder label: () -> Label
    ) {
        self.init(.date(selection), in: nil, components: displayedComponents, label: label())
    }

    /// A picker of a date inside a range of dates, with a label the app builds, as
    /// `DatePicker.init(selection:in:displayedComponents:label:)`.
    /// - Parameters:
    ///   - selection: The date the picker shows and changes.
    ///   - range: The allowed dates, from the earliest to the latest.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    ///   - label: A view that says what the date is for.
    @_alwaysEmitIntoClient
    public init(
        selection: Binding<Date>,
        in range: ClosedRange<Date>,
        displayedComponents: Components = [.hourAndMinute, .date],
        @ViewBuilder label: () -> Label
    ) {
        self.init(.date(selection), in: range, components: displayedComponents, label: label())
    }

    /// A picker of a date inside a range of dates, with a label the app builds, as
    /// `DatePicker.init(selection:in:displayedComponents:label:)`.
    /// - Parameters:
    ///   - selection: The date the picker shows and changes.
    ///   - range: The allowed dates, from the earliest one on.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    ///   - label: A view that says what the date is for.
    @_alwaysEmitIntoClient
    public init(
        selection: Binding<Date>,
        in range: PartialRangeFrom<Date>,
        displayedComponents: Components = [.hourAndMinute, .date],
        @ViewBuilder label: () -> Label
    ) {
        self.init(.date(selection), in: range, components: displayedComponents, label: label())
    }

    /// A picker of a date inside a range of dates, with a label the app builds, as
    /// `DatePicker.init(selection:in:displayedComponents:label:)`.
    /// - Parameters:
    ///   - selection: The date the picker shows and changes.
    ///   - range: The allowed dates, up to the latest one.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    ///   - label: A view that says what the date is for.
    @_alwaysEmitIntoClient
    public init(
        selection: Binding<Date>,
        in range: PartialRangeThrough<Date>,
        displayedComponents: Components = [.hourAndMinute, .date],
        @ViewBuilder label: () -> Label
    ) {
        self.init(.date(selection), in: range, components: displayedComponents, label: label())
    }
}

// MARK: The selections of the iOS controls, each an extension

nonisolated extension MacDatePicker {
    /// A picker of a date that can be absent, as `UICalendarSelectionSingleDate`, in every style.
    /// `nil` selects no day in the month and shows dashes in the field, and Delete clears the
    /// date, as `MacDatePickerControl.selectedDate` describes.
    /// - Parameters:
    ///   - selection: The date the picker shows and changes. `nil` is no date.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    ///   - label: A view that says what the date is for.
    public init(
        selection: Binding<Date?>,
        displayedComponents: Components = [.hourAndMinute, .date],
        @ViewBuilder label: () -> Label
    ) {
        self.init(.optionalDate(selection), in: nil, components: displayedComponents, label: label())
    }

    /// A picker of a date that can be absent, inside a range of dates.
    /// - Parameters:
    ///   - selection: The date the picker shows and changes. `nil` is no date.
    ///   - range: The allowed dates, from the earliest to the latest.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    ///   - label: A view that says what the date is for.
    @_alwaysEmitIntoClient
    public init(
        selection: Binding<Date?>,
        in range: ClosedRange<Date>,
        displayedComponents: Components = [.hourAndMinute, .date],
        @ViewBuilder label: () -> Label
    ) {
        self.init(.optionalDate(selection), in: range, components: displayedComponents, label: label())
    }

    /// A picker of a date that can be absent, inside a range of dates.
    /// - Parameters:
    ///   - selection: The date the picker shows and changes. `nil` is no date.
    ///   - range: The allowed dates, from the earliest one on.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    ///   - label: A view that says what the date is for.
    @_alwaysEmitIntoClient
    public init(
        selection: Binding<Date?>,
        in range: PartialRangeFrom<Date>,
        displayedComponents: Components = [.hourAndMinute, .date],
        @ViewBuilder label: () -> Label
    ) {
        self.init(.optionalDate(selection), in: range, components: displayedComponents, label: label())
    }

    /// A picker of a date that can be absent, inside a range of dates.
    /// - Parameters:
    ///   - selection: The date the picker shows and changes. `nil` is no date.
    ///   - range: The allowed dates, up to the latest one.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    ///   - label: A view that says what the date is for.
    @_alwaysEmitIntoClient
    public init(
        selection: Binding<Date?>,
        in range: PartialRangeThrough<Date>,
        displayedComponents: Components = [.hourAndMinute, .date],
        @ViewBuilder label: () -> Label
    ) {
        self.init(.optionalDate(selection), in: range, components: displayedComponents, label: label())
    }

    /// A picker of a whole week, as `UICalendarSelectionWeekOfYear`. It shows the month in every
    /// style. The binding holds the week of the year and the year for that week, and a year,
    /// month and day name the week of that day.
    /// - Parameters:
    ///   - weekOfYear: The week the picker shows and changes: its week of the year and the year for that week.
    ///   - label: A view that says what the week is for.
    public init(weekOfYear: Binding<DateComponents>, @ViewBuilder label: () -> Label) {
        self.init(.weekOfYear(weekOfYear), label: label())
    }

    /// A picker of a whole week inside a range of dates.
    /// - Parameters:
    ///   - weekOfYear: The week the picker shows and changes: its week of the year and the year for that week.
    ///   - range: The allowed dates, from the earliest to the latest.
    ///   - label: A view that says what the week is for.
    @_alwaysEmitIntoClient
    public init(
        weekOfYear: Binding<DateComponents>, in range: ClosedRange<Date>, @ViewBuilder label: () -> Label
    ) {
        self.init(.weekOfYear(weekOfYear), in: range, label: label())
    }

    /// A picker of a whole week inside a range of dates.
    /// - Parameters:
    ///   - weekOfYear: The week the picker shows and changes: its week of the year and the year for that week.
    ///   - range: The allowed dates, from the earliest one on.
    ///   - label: A view that says what the week is for.
    @_alwaysEmitIntoClient
    public init(
        weekOfYear: Binding<DateComponents>, in range: PartialRangeFrom<Date>, @ViewBuilder label: () -> Label
    ) {
        self.init(.weekOfYear(weekOfYear), in: range, label: label())
    }

    /// A picker of a whole week inside a range of dates.
    /// - Parameters:
    ///   - weekOfYear: The week the picker shows and changes: its week of the year and the year for that week.
    ///   - range: The allowed dates, up to the latest one.
    ///   - label: A view that says what the week is for.
    @_alwaysEmitIntoClient
    public init(
        weekOfYear: Binding<DateComponents>, in range: PartialRangeThrough<Date>, @ViewBuilder label: () -> Label
    ) {
        self.init(.weekOfYear(weekOfYear), in: range, label: label())
    }
}

// MARK: A length of time, which neither native control has on the Mac

nonisolated extension MacDatePicker {
    /// A picker of a length of time in seconds, shown as hours, minutes and seconds in a field
    /// with a stepper, as `MacDatePickerControl.duration` describes. Every style shows the field,
    /// and the plain field style hides the stepper.
    /// - Parameters:
    ///   - duration: The length of time in seconds.
    ///   - maxDuration: The longest length of time, or `nil` for 23 hours 59 minutes 59 seconds.
    ///   - label: The label of the picker.
    public init(
        duration: Binding<TimeInterval>, maxDuration: TimeInterval? = nil, @ViewBuilder label: () -> Label
    ) {
        self.init(.duration(duration, longest: maxDuration), label: label())
    }

    /// A picker of a length of time as a `Duration`, in whole seconds.
    /// - Parameters:
    ///   - duration: The length of time, in whole seconds.
    ///   - maxDuration: The longest length of time, or `nil` for 23 hours 59 minutes 59 seconds.
    ///   - label: A view that says what the length of time is for.
    public init(duration: Binding<Duration>, maxDuration: Duration? = nil, @ViewBuilder label: () -> Label) {
        let seconds = Binding<TimeInterval>(
            get: { TimeInterval(duration.wrappedValue.components.seconds) },
            set: { duration.wrappedValue = .seconds($0) })
        self.init(
            duration: seconds, maxDuration: maxDuration.map { TimeInterval($0.components.seconds) }, label: label)
    }
}

// MARK: A text label

nonisolated extension MacDatePicker where Label == Text {
    /// A picker of a date whose label is a localized string key, as
    /// `DatePicker.init(_:selection:displayedComponents:)`.
    /// - Parameters:
    ///   - titleKey: The key of the localized title, which says what the date is for.
    ///   - selection: The date the picker shows and changes.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    public init(
        _ titleKey: LocalizedStringKey, selection: Binding<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, displayedComponents: displayedComponents) { Text(titleKey) }
    }

    /// A picker of a date inside a range of dates, whose label is a localized string key, as
    /// `DatePicker.init(_:selection:in:displayedComponents:)`.
    /// - Parameters:
    ///   - titleKey: The key of the localized title, which says what the date is for.
    ///   - selection: The date the picker shows and changes.
    ///   - range: The allowed dates, from the earliest to the latest.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    @_alwaysEmitIntoClient
    public init(
        _ titleKey: LocalizedStringKey, selection: Binding<Date>, in range: ClosedRange<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(titleKey) }
    }

    /// A picker of a date inside a range of dates, whose label is a localized string key, as
    /// `DatePicker.init(_:selection:in:displayedComponents:)`.
    /// - Parameters:
    ///   - titleKey: The key of the localized title, which says what the date is for.
    ///   - selection: The date the picker shows and changes.
    ///   - range: The allowed dates, from the earliest one on.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    @_alwaysEmitIntoClient
    public init(
        _ titleKey: LocalizedStringKey, selection: Binding<Date>, in range: PartialRangeFrom<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(titleKey) }
    }

    /// A picker of a date inside a range of dates, whose label is a localized string key, as
    /// `DatePicker.init(_:selection:in:displayedComponents:)`.
    /// - Parameters:
    ///   - titleKey: The key of the localized title, which says what the date is for.
    ///   - selection: The date the picker shows and changes.
    ///   - range: The allowed dates, up to the latest one.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    @_alwaysEmitIntoClient
    public init(
        _ titleKey: LocalizedStringKey, selection: Binding<Date>, in range: PartialRangeThrough<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(titleKey) }
    }

    /// A picker whose label is a localized string resource, as `DatePicker` takes one.
    /// - Parameters:
    ///   - titleResource: The localized string resource of the title, which says what the date is for.
    ///   - selection: The date the picker shows and changes.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    @_disfavoredOverload
    public init(
        _ titleResource: LocalizedStringResource, selection: Binding<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, displayedComponents: displayedComponents) { Text(titleResource) }
    }

    /// A picker inside a range of dates whose label is a localized string resource.
    /// - Parameters:
    ///   - titleResource: The localized string resource of the title, which says what the date is for.
    ///   - selection: The date the picker shows and changes.
    ///   - range: The allowed dates, from the earliest to the latest.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    @_disfavoredOverload
    @_alwaysEmitIntoClient
    public init(
        _ titleResource: LocalizedStringResource, selection: Binding<Date>, in range: ClosedRange<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(titleResource) }
    }

    /// A picker inside a range of dates whose label is a localized string resource.
    /// - Parameters:
    ///   - titleResource: The localized string resource of the title, which says what the date is for.
    ///   - selection: The date the picker shows and changes.
    ///   - range: The allowed dates, from the earliest one on.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    @_disfavoredOverload
    @_alwaysEmitIntoClient
    public init(
        _ titleResource: LocalizedStringResource, selection: Binding<Date>, in range: PartialRangeFrom<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(titleResource) }
    }

    /// A picker inside a range of dates whose label is a localized string resource.
    /// - Parameters:
    ///   - titleResource: The localized string resource of the title, which says what the date is for.
    ///   - selection: The date the picker shows and changes.
    ///   - range: The allowed dates, up to the latest one.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    @_disfavoredOverload
    @_alwaysEmitIntoClient
    public init(
        _ titleResource: LocalizedStringResource, selection: Binding<Date>, in range: PartialRangeThrough<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(titleResource) }
    }

    /// A picker of a date whose label is a string, as `DatePicker.init(_:selection:displayedComponents:)`.
    /// - Parameters:
    ///   - title: The title, which says what the date is for. It is shown as written.
    ///   - selection: The date the picker shows and changes.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    @_disfavoredOverload
    public init(
        _ title: some StringProtocol, selection: Binding<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, displayedComponents: displayedComponents) { Text(title) }
    }

    /// A picker of a date inside a range of dates, whose label is a string, as
    /// `DatePicker.init(_:selection:in:displayedComponents:)`.
    /// - Parameters:
    ///   - title: The title, which says what the date is for. It is shown as written.
    ///   - selection: The date the picker shows and changes.
    ///   - range: The allowed dates, from the earliest to the latest.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    @_disfavoredOverload
    @_alwaysEmitIntoClient
    public init(
        _ title: some StringProtocol, selection: Binding<Date>, in range: ClosedRange<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(title) }
    }

    /// A picker of a date inside a range of dates, whose label is a string, as
    /// `DatePicker.init(_:selection:in:displayedComponents:)`.
    /// - Parameters:
    ///   - title: The title, which says what the date is for. It is shown as written.
    ///   - selection: The date the picker shows and changes.
    ///   - range: The allowed dates, from the earliest one on.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    @_disfavoredOverload
    @_alwaysEmitIntoClient
    public init(
        _ title: some StringProtocol, selection: Binding<Date>, in range: PartialRangeFrom<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(title) }
    }

    /// A picker of a date inside a range of dates, whose label is a string, as
    /// `DatePicker.init(_:selection:in:displayedComponents:)`.
    /// - Parameters:
    ///   - title: The title, which says what the date is for. It is shown as written.
    ///   - selection: The date the picker shows and changes.
    ///   - range: The allowed dates, up to the latest one.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    @_disfavoredOverload
    @_alwaysEmitIntoClient
    public init(
        _ title: some StringProtocol, selection: Binding<Date>, in range: PartialRangeThrough<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(title) }
    }

    /// A picker of a date that can be absent, with a text label.
    /// - Parameters:
    ///   - titleKey: The key of the localized title, which says what the date is for.
    ///   - selection: The date the picker shows and changes. `nil` is no date.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    public init(
        _ titleKey: LocalizedStringKey, selection: Binding<Date?>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, displayedComponents: displayedComponents) { Text(titleKey) }
    }

    /// A picker of a date that can be absent, inside a range of dates, with a text label.
    /// - Parameters:
    ///   - titleKey: The key of the localized title, which says what the date is for.
    ///   - selection: The date the picker shows and changes. `nil` is no date.
    ///   - range: The allowed dates, from the earliest to the latest.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    @_alwaysEmitIntoClient
    public init(
        _ titleKey: LocalizedStringKey, selection: Binding<Date?>, in range: ClosedRange<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(titleKey) }
    }

    /// A picker of a date that can be absent, inside a range of dates, with a text label.
    /// - Parameters:
    ///   - titleKey: The key of the localized title, which says what the date is for.
    ///   - selection: The date the picker shows and changes. `nil` is no date.
    ///   - range: The allowed dates, from the earliest one on.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    @_alwaysEmitIntoClient
    public init(
        _ titleKey: LocalizedStringKey, selection: Binding<Date?>, in range: PartialRangeFrom<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(titleKey) }
    }

    /// A picker of a date that can be absent, inside a range of dates, with a text label.
    /// - Parameters:
    ///   - titleKey: The key of the localized title, which says what the date is for.
    ///   - selection: The date the picker shows and changes. `nil` is no date.
    ///   - range: The allowed dates, up to the latest one.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    @_alwaysEmitIntoClient
    public init(
        _ titleKey: LocalizedStringKey, selection: Binding<Date?>, in range: PartialRangeThrough<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(titleKey) }
    }

    /// A picker of a whole week, with a text label.
    /// - Parameters:
    ///   - titleKey: The key of the localized title, which says what the week is for.
    ///   - weekOfYear: The week the picker shows and changes: its week of the year and the year for that week.
    public init(_ titleKey: LocalizedStringKey, weekOfYear: Binding<DateComponents>) {
        self.init(weekOfYear: weekOfYear) { Text(titleKey) }
    }

    /// A picker of a length of time in seconds, with a text label.
    /// - Parameters:
    ///   - titleKey: The key of the localized title, which says what the length of time is for.
    ///   - duration: The length of time in seconds.
    ///   - maxDuration: The longest length of time, or `nil` for 23 hours 59 minutes 59 seconds.
    public init(_ titleKey: LocalizedStringKey, duration: Binding<TimeInterval>, maxDuration: TimeInterval? = nil) {
        self.init(duration: duration, maxDuration: maxDuration) { Text(titleKey) }
    }

    /// A picker of a length of time as a `Duration`, with a text label.
    /// - Parameters:
    ///   - titleKey: The key of the localized title, which says what the length of time is for.
    ///   - duration: The length of time, in whole seconds.
    ///   - maxDuration: The longest length of time, or `nil` for 23 hours 59 minutes 59 seconds.
    public init(_ titleKey: LocalizedStringKey, duration: Binding<Duration>, maxDuration: Duration? = nil) {
        self.init(duration: duration, maxDuration: maxDuration) { Text(titleKey) }
    }

    /// A picker of a whole week inside a range of dates, with a text label.
    /// - Parameters:
    ///   - titleKey: The key of the localized title, which says what the week is for.
    ///   - weekOfYear: The week the picker shows and changes: its week of the year and the year for that week.
    ///   - range: The allowed dates, from the earliest to the latest.
    @_alwaysEmitIntoClient
    public init(
        _ titleKey: LocalizedStringKey, weekOfYear: Binding<DateComponents>, in range: ClosedRange<Date>
    ) {
        self.init(weekOfYear: weekOfYear, in: range) { Text(titleKey) }
    }

    /// A picker of a whole week inside a range of dates, with a text label.
    /// - Parameters:
    ///   - titleKey: The key of the localized title, which says what the week is for.
    ///   - weekOfYear: The week the picker shows and changes: its week of the year and the year for that week.
    ///   - range: The allowed dates, from the earliest one on.
    @_alwaysEmitIntoClient
    public init(
        _ titleKey: LocalizedStringKey, weekOfYear: Binding<DateComponents>, in range: PartialRangeFrom<Date>
    ) {
        self.init(weekOfYear: weekOfYear, in: range) { Text(titleKey) }
    }

    /// A picker of a whole week inside a range of dates, with a text label.
    /// - Parameters:
    ///   - titleKey: The key of the localized title, which says what the week is for.
    ///   - weekOfYear: The week the picker shows and changes: its week of the year and the year for that week.
    ///   - range: The allowed dates, up to the latest one.
    @_alwaysEmitIntoClient
    public init(
        _ titleKey: LocalizedStringKey, weekOfYear: Binding<DateComponents>, in range: PartialRangeThrough<Date>
    ) {
        self.init(weekOfYear: weekOfYear, in: range) { Text(titleKey) }
    }
}

// MARK: The other titles of the extension kinds

/// The selections that `DatePicker` lacks take the same three kinds of title as a date does: a
/// localized string resource and any string, beside the localized string key
/// ([#66](https://github.com/martonpaulo/MacDatePicker/issues/66)).
nonisolated extension MacDatePicker where Label == Text {
    /// A picker of a date that can be absent, whose label is a localized string resource.
    /// - Parameters:
    ///   - titleResource: The localized string resource of the title, which says what the date is for.
    ///   - selection: The date the picker shows and changes. `nil` is no date.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    @_disfavoredOverload
    public init(
        _ titleResource: LocalizedStringResource, selection: Binding<Date?>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, displayedComponents: displayedComponents) { Text(titleResource) }
    }

    /// A picker of a date that can be absent, inside a range of dates, whose label is a localized
    /// string resource.
    /// - Parameters:
    ///   - titleResource: The localized string resource of the title, which says what the date is for.
    ///   - selection: The date the picker shows and changes. `nil` is no date.
    ///   - range: The allowed dates, from the earliest to the latest.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    @_disfavoredOverload
    @_alwaysEmitIntoClient
    public init(
        _ titleResource: LocalizedStringResource, selection: Binding<Date?>, in range: ClosedRange<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(titleResource) }
    }

    /// A picker of a date that can be absent, inside a range of dates, whose label is a localized
    /// string resource.
    /// - Parameters:
    ///   - titleResource: The localized string resource of the title, which says what the date is for.
    ///   - selection: The date the picker shows and changes. `nil` is no date.
    ///   - range: The allowed dates, from the earliest one on.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    @_disfavoredOverload
    @_alwaysEmitIntoClient
    public init(
        _ titleResource: LocalizedStringResource, selection: Binding<Date?>, in range: PartialRangeFrom<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(titleResource) }
    }

    /// A picker of a date that can be absent, inside a range of dates, whose label is a localized
    /// string resource.
    /// - Parameters:
    ///   - titleResource: The localized string resource of the title, which says what the date is for.
    ///   - selection: The date the picker shows and changes. `nil` is no date.
    ///   - range: The allowed dates, up to the latest one.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    @_disfavoredOverload
    @_alwaysEmitIntoClient
    public init(
        _ titleResource: LocalizedStringResource, selection: Binding<Date?>, in range: PartialRangeThrough<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(titleResource) }
    }

    /// A picker of a date that can be absent, whose label is a string.
    /// - Parameters:
    ///   - title: The title, which says what the date is for. It is shown as written.
    ///   - selection: The date the picker shows and changes. `nil` is no date.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    @_disfavoredOverload
    public init(
        _ title: some StringProtocol, selection: Binding<Date?>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, displayedComponents: displayedComponents) { Text(title) }
    }

    /// A picker of a date that can be absent, inside a range of dates, whose label is a string.
    /// - Parameters:
    ///   - title: The title, which says what the date is for. It is shown as written.
    ///   - selection: The date the picker shows and changes. `nil` is no date.
    ///   - range: The allowed dates, from the earliest to the latest.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    @_disfavoredOverload
    @_alwaysEmitIntoClient
    public init(
        _ title: some StringProtocol, selection: Binding<Date?>, in range: ClosedRange<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(title) }
    }

    /// A picker of a date that can be absent, inside a range of dates, whose label is a string.
    /// - Parameters:
    ///   - title: The title, which says what the date is for. It is shown as written.
    ///   - selection: The date the picker shows and changes. `nil` is no date.
    ///   - range: The allowed dates, from the earliest one on.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    @_disfavoredOverload
    @_alwaysEmitIntoClient
    public init(
        _ title: some StringProtocol, selection: Binding<Date?>, in range: PartialRangeFrom<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(title) }
    }

    /// A picker of a date that can be absent, inside a range of dates, whose label is a string.
    /// - Parameters:
    ///   - title: The title, which says what the date is for. It is shown as written.
    ///   - selection: The date the picker shows and changes. `nil` is no date.
    ///   - range: The allowed dates, up to the latest one.
    ///   - displayedComponents: The parts of the date the picker shows, by default the date with the hour and minute.
    @_disfavoredOverload
    @_alwaysEmitIntoClient
    public init(
        _ title: some StringProtocol, selection: Binding<Date?>, in range: PartialRangeThrough<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(title) }
    }

    /// A picker of a whole week, whose label is a localized string resource.
    /// - Parameters:
    ///   - titleResource: The localized string resource of the title, which says what the week is for.
    ///   - weekOfYear: The week the picker shows and changes: its week of the year and the year for that week.
    @_disfavoredOverload
    public init(_ titleResource: LocalizedStringResource, weekOfYear: Binding<DateComponents>) {
        self.init(weekOfYear: weekOfYear) { Text(titleResource) }
    }

    /// A picker of a whole week inside a range of dates, whose label is a localized string resource.
    /// - Parameters:
    ///   - titleResource: The localized string resource of the title, which says what the week is for.
    ///   - weekOfYear: The week the picker shows and changes: its week of the year and the year for that week.
    ///   - range: The allowed dates, from the earliest to the latest.
    @_disfavoredOverload
    @_alwaysEmitIntoClient
    public init(
        _ titleResource: LocalizedStringResource, weekOfYear: Binding<DateComponents>,
        in range: ClosedRange<Date>
    ) {
        self.init(weekOfYear: weekOfYear, in: range) { Text(titleResource) }
    }

    /// A picker of a whole week inside a range of dates, whose label is a localized string resource.
    /// - Parameters:
    ///   - titleResource: The localized string resource of the title, which says what the week is for.
    ///   - weekOfYear: The week the picker shows and changes: its week of the year and the year for that week.
    ///   - range: The allowed dates, from the earliest one on.
    @_disfavoredOverload
    @_alwaysEmitIntoClient
    public init(
        _ titleResource: LocalizedStringResource, weekOfYear: Binding<DateComponents>,
        in range: PartialRangeFrom<Date>
    ) {
        self.init(weekOfYear: weekOfYear, in: range) { Text(titleResource) }
    }

    /// A picker of a whole week inside a range of dates, whose label is a localized string resource.
    /// - Parameters:
    ///   - titleResource: The localized string resource of the title, which says what the week is for.
    ///   - weekOfYear: The week the picker shows and changes: its week of the year and the year for that week.
    ///   - range: The allowed dates, up to the latest one.
    @_disfavoredOverload
    @_alwaysEmitIntoClient
    public init(
        _ titleResource: LocalizedStringResource, weekOfYear: Binding<DateComponents>,
        in range: PartialRangeThrough<Date>
    ) {
        self.init(weekOfYear: weekOfYear, in: range) { Text(titleResource) }
    }

    /// A picker of a whole week, whose label is a string.
    /// - Parameters:
    ///   - title: The title, which says what the week is for. It is shown as written.
    ///   - weekOfYear: The week the picker shows and changes: its week of the year and the year for that week.
    @_disfavoredOverload
    public init(_ title: some StringProtocol, weekOfYear: Binding<DateComponents>) {
        self.init(weekOfYear: weekOfYear) { Text(title) }
    }

    /// A picker of a whole week inside a range of dates, whose label is a string.
    /// - Parameters:
    ///   - title: The title, which says what the week is for. It is shown as written.
    ///   - weekOfYear: The week the picker shows and changes: its week of the year and the year for that week.
    ///   - range: The allowed dates, from the earliest to the latest.
    @_disfavoredOverload
    @_alwaysEmitIntoClient
    public init(_ title: some StringProtocol, weekOfYear: Binding<DateComponents>, in range: ClosedRange<Date>) {
        self.init(weekOfYear: weekOfYear, in: range) { Text(title) }
    }

    /// A picker of a whole week inside a range of dates, whose label is a string.
    /// - Parameters:
    ///   - title: The title, which says what the week is for. It is shown as written.
    ///   - weekOfYear: The week the picker shows and changes: its week of the year and the year for that week.
    ///   - range: The allowed dates, from the earliest one on.
    @_disfavoredOverload
    @_alwaysEmitIntoClient
    public init(_ title: some StringProtocol, weekOfYear: Binding<DateComponents>, in range: PartialRangeFrom<Date>) {
        self.init(weekOfYear: weekOfYear, in: range) { Text(title) }
    }

    /// A picker of a whole week inside a range of dates, whose label is a string.
    /// - Parameters:
    ///   - title: The title, which says what the week is for. It is shown as written.
    ///   - weekOfYear: The week the picker shows and changes: its week of the year and the year for that week.
    ///   - range: The allowed dates, up to the latest one.
    @_disfavoredOverload
    @_alwaysEmitIntoClient
    public init(_ title: some StringProtocol, weekOfYear: Binding<DateComponents>, in range: PartialRangeThrough<Date>)
    {
        self.init(weekOfYear: weekOfYear, in: range) { Text(title) }
    }

    /// A picker of a length of time in seconds, whose label is a localized string resource.
    /// - Parameters:
    ///   - titleResource: The localized string resource of the title, which says what the length of time is for.
    ///   - duration: The length of time in seconds.
    ///   - maxDuration: The longest length of time, or `nil` for 23 hours 59 minutes 59 seconds.
    @_disfavoredOverload
    public init(
        _ titleResource: LocalizedStringResource, duration: Binding<TimeInterval>, maxDuration: TimeInterval? = nil
    ) {
        self.init(duration: duration, maxDuration: maxDuration) { Text(titleResource) }
    }

    /// A picker of a length of time in seconds, whose label is a string.
    /// - Parameters:
    ///   - title: The title, which says what the length of time is for. It is shown as written.
    ///   - duration: The length of time in seconds.
    ///   - maxDuration: The longest length of time, or `nil` for 23 hours 59 minutes 59 seconds.
    @_disfavoredOverload
    public init(_ title: some StringProtocol, duration: Binding<TimeInterval>, maxDuration: TimeInterval? = nil) {
        self.init(duration: duration, maxDuration: maxDuration) { Text(title) }
    }

    /// A picker of a length of time as a `Duration`, whose label is a localized string resource.
    /// - Parameters:
    ///   - titleResource: The localized string resource of the title, which says what the length of time is for.
    ///   - duration: The length of time, in whole seconds.
    ///   - maxDuration: The longest length of time, or `nil` for 23 hours 59 minutes 59 seconds.
    @_disfavoredOverload
    public init(_ titleResource: LocalizedStringResource, duration: Binding<Duration>, maxDuration: Duration? = nil) {
        self.init(duration: duration, maxDuration: maxDuration) { Text(titleResource) }
    }

    /// A picker of a length of time as a `Duration`, whose label is a string.
    /// - Parameters:
    ///   - title: The title, which says what the length of time is for. It is shown as written.
    ///   - duration: The length of time, in whole seconds.
    ///   - maxDuration: The longest length of time, or `nil` for 23 hours 59 minutes 59 seconds.
    @_disfavoredOverload
    public init(_ title: some StringProtocol, duration: Binding<Duration>, maxDuration: Duration? = nil) {
        self.init(duration: duration, maxDuration: maxDuration) { Text(title) }
    }
}
