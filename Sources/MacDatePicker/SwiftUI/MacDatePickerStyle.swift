import AppKit
import SwiftUI

/// The look and the behaviour of the `MacDatePicker` views in a view hierarchy, as SwiftUI's
/// `DatePickerStyle`.
///
/// Choose one of the five system styles with `macDatePickerStyle(_:)`, such as
/// `.macDatePickerStyle(.compact)`. A type of the app's own conforms by giving `makeBody`: it
/// builds its view from the label and the binding of the configuration, or places a system
/// style, as `MacGraphicalDatePickerStyle().makeBody(configuration: configuration)`. A style
/// that places a `MacDatePicker` in its own body never ends.
@MainActor public protocol MacDatePickerStyle {
    /// The view of a picker in this style.
    associatedtype Body: View

    /// The view of a picker with the label, the binding and the limits given.
    @ViewBuilder func makeBody(configuration: Configuration) -> Body

    /// What a style builds its view from.
    typealias Configuration = MacDatePickerStyleConfiguration
}

/// What a `MacDatePickerStyle` builds the view of a picker from, as SwiftUI's
/// `DatePickerStyleConfiguration`.
nonisolated public struct MacDatePickerStyleConfiguration {
    /// The label of the picker, whatever view the app gave.
    nonisolated public struct Label: View {
        let content: AnyView

        @MainActor public var body: some View { content }
    }

    /// The label of the picker.
    public let label: Label
    /// The date the picker shows and changes. A picker of a date that can be absent reads the
    /// present instant while it has none, and a picker of a week reads the first day of the week
    /// in the person's current calendar.
    @Binding public var selection: Date
    /// The earliest date the picker allows, or `nil` for no limit.
    public var minimumDate: Date?
    /// The latest date the picker allows, or `nil` for no limit.
    public var maximumDate: Date?
    /// The parts of the date the picker shows.
    public var displayedComponents: DatePickerComponents

    /// The value the picker binds to, which the system styles show in each of its kinds.
    let value: MacDatePickerValue

    init(
        label: some View, value: MacDatePickerValue, range: (any MacDatePickerRange)?, components: DatePickerComponents
    ) {
        self.label = Label(content: AnyView(label))
        self.value = value
        _selection = value.date
        let limits = range?.datePickerLimits
        minimumDate = limits?.earliest
        maximumDate = limits?.latest
        displayedComponents = components
    }
}

/// The five looks of the control that the system styles choose among.
enum MacDatePickerLook: Hashable, Sendable {
    case automatic
    case field
    case stepperField
    case compact
    case graphical

    var controlStyle: NSDatePicker.Style {
        switch self {
        // SwiftUI's compact style makes a field with a stepper on macOS, measured on macOS 27.
        case .automatic, .stepperField, .compact: .textFieldAndStepper
        case .field: .textField
        case .graphical: .clockAndCalendar
        }
    }

    /// SwiftUI turns the calendar overlay on in each text style of its `NSDatePicker`, not only in
    /// the compact one, measured on macOS 27
    /// ([#31](https://github.com/martonpaulo/MacDatePicker/issues/31)).
    var presentsCalendarOverlay: Bool { self != .graphical }
}

/// The view of a system style: the control in one of its looks, beside the label.
struct MacDatePickerSystemBody: View {
    let configuration: MacDatePickerStyleConfiguration
    let look: MacDatePickerLook
    /// In a grouped form the stepper stands inside the field's box, as in the native number field
    /// with arrows (#188).
    @State private var isInGroupedForm = false

    /// A duration is a field in every style, and some values only the month can show.
    private var isField: Bool {
        let value = configuration.value
        return value.kind == .duration || look != .graphical && !value.needsMonth
    }

    var body: some View {
        LabeledContent {
            MacDatePickerHost(
                value: configuration.value, minDate: configuration.minimumDate, maxDate: configuration.maximumDate,
                elements: MacDatePickerHost.elements(for: configuration.displayedComponents)
            )
            .environment(\.macDatePickerLook, look)
            .environment(\.macDatePickerIsInGroupedForm, isInGroupedForm)
            .modifier(FieldBaseline(isField: isField))
        } label: {
            configuration.label
        }
        .modifier(GroupedFormReader(isInGroupedForm: $isInGroupedForm))
    }
}

/// The default style: a field with a stepper that shows the calendar in a pop-up for a date
/// part, as `DefaultDatePickerStyle` on macOS.
nonisolated public struct MacDefaultDatePickerStyle: MacDatePickerStyle {
    /// The default style.
    public init() {}

    @MainActor public func makeBody(configuration: Configuration) -> some View {
        MacDatePickerSystemBody(configuration: configuration, look: .automatic)
    }
}

/// An editable field that shows the calendar in a pop-up for a date part, as
/// `FieldDatePickerStyle`.
nonisolated public struct MacFieldDatePickerStyle: MacDatePickerStyle {
    /// The style of an editable field.
    public init() {}

    @MainActor public func makeBody(configuration: Configuration) -> some View {
        MacDatePickerSystemBody(configuration: configuration, look: .field)
    }
}

/// An editable field with a stepper that moves the selected part and shows the calendar in a
/// pop-up for a date part, as `StepperFieldDatePickerStyle`.
nonisolated public struct MacStepperFieldDatePickerStyle: MacDatePickerStyle {
    /// The style of an editable field with a stepper.
    public init() {}

    @MainActor public func makeBody(configuration: Configuration) -> some View {
        MacDatePickerSystemBody(configuration: configuration, look: .stepperField)
    }
}

/// An editable field with a stepper that shows the calendar in a pop-up for a date part, as
/// `CompactDatePickerStyle` on macOS.
nonisolated public struct MacCompactDatePickerStyle: MacDatePickerStyle {
    /// The style of an editable field with a stepper and a calendar in a pop-up.
    public init() {}

    @MainActor public func makeBody(configuration: Configuration) -> some View {
        MacDatePickerSystemBody(configuration: configuration, look: .compact)
    }
}

/// The calendar, the clock, or both, as `GraphicalDatePickerStyle`.
nonisolated public struct MacGraphicalDatePickerStyle: MacDatePickerStyle {
    /// The style of the calendar and the clock.
    public init() {}

    @MainActor public func makeBody(configuration: Configuration) -> some View {
        MacDatePickerSystemBody(configuration: configuration, look: .graphical)
    }
}

extension MacDatePickerStyle where Self == MacDefaultDatePickerStyle {
    /// The default: a field with a stepper, as `DatePicker` shows on macOS.
    public static var automatic: Self { Self() }
}

extension MacDatePickerStyle where Self == MacFieldDatePickerStyle {
    /// An editable field.
    public static var field: Self { Self() }
}

extension MacDatePickerStyle where Self == MacStepperFieldDatePickerStyle {
    /// An editable field with a stepper that moves the selected part.
    public static var stepperField: Self { Self() }
}

extension MacDatePickerStyle where Self == MacCompactDatePickerStyle {
    /// An editable field with a stepper that shows the calendar in a pop-up for a date part.
    public static var compact: Self { Self() }
}

extension MacDatePickerStyle where Self == MacGraphicalDatePickerStyle {
    /// The calendar, the clock, or both.
    public static var graphical: Self { Self() }
}

/// The key of the style in the environment. It is nonisolated, as SwiftUI's own keys, so a
/// nonisolated `MacDatePicker` reads the style through it.
nonisolated private struct MacDatePickerStyleKey: EnvironmentKey {
    static var defaultValue: any MacDatePickerStyle { MacDefaultDatePickerStyle() }
}

nonisolated extension EnvironmentValues {
    var macDatePickerStyle: any MacDatePickerStyle {
        get { self[MacDatePickerStyleKey.self] }
        set { self[MacDatePickerStyleKey.self] = newValue }
    }
}

extension EnvironmentValues {
    /// The look a system style gives its control.
    @Entry var macDatePickerLook = MacDatePickerLook.automatic
    /// Whether the picker stands in a grouped form.
    @Entry var macDatePickerIsInGroupedForm = false
}

extension View {
    /// Sets the style of the `MacDatePicker` views inside this view, as `datePickerStyle(_:)`
    /// does for `DatePicker`.
    nonisolated public func macDatePickerStyle(_ style: some MacDatePickerStyle) -> some View {
        environment(\.macDatePickerStyle, style)
    }
}
