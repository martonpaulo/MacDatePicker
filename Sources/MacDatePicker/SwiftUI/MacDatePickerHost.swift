import AppKit
import SwiftUI

/// What a SwiftUI picker binds to: the date of `DatePicker`, or the value of one of the selection
/// kinds that the iOS controls have. It is `indirect`: each value is one reference, so the
/// structs that hold it copy and destroy it in a few instructions, which saves about 9 KB of an
/// app (#122).
@usableFromInline
nonisolated indirect enum MacDatePickerValue {
    case date(Binding<Date>)
    case optionalDate(Binding<Date?>)
    case dates(Binding<Set<DateComponents>>)
    case weekOfYear(Binding<DateComponents>)
    /// A length of time in seconds, and the longest one, or `nil` for the control's default.
    case duration(Binding<TimeInterval>, longest: TimeInterval?)

    var kind: MacDatePickerSelectionKind {
        switch self {
        case .date: .native
        case .optionalDate: .optionalDate
        case .dates: .multipleDates
        case .weekOfYear: .weekOfYear
        case .duration: .duration
        }
    }

    /// Whether only the month can show the value, so the picker is graphical in every style.
    var needsMonth: Bool { kind == .multipleDates || kind == .weekOfYear }

    /// The value as one date, which a style's configuration gives. A date that is absent reads
    /// the present instant, and a week is its first day in the person's current calendar.
    var date: Binding<Date> {
        switch self {
        case .date(let date): date
        case .optionalDate(let date): Binding(get: { date.wrappedValue ?? .now }, set: { date.wrappedValue = $0 })
        case .weekOfYear(let week):
            Binding(
                get: { Calendar.current.date(from: week.wrappedValue) ?? .now },
                set: {
                    week.wrappedValue = Calendar.current.dateComponents(
                        [.era, .weekOfYear, .yearForWeekOfYear], from: $0)
                })
        // Several days are no date: `MacMultiDatePicker` has no style, so no style reads this.
        // A length of time is no date either: a style shows it by `MacDatePickerSystemBody`.
        case .dates, .duration: .constant(.now)
        }
    }
}

/// Hosts the AppKit control and keeps it and the binding equal.
struct MacDatePickerHost: NSViewRepresentable {
    let value: MacDatePickerValue
    let minDate: Date?
    let maxDate: Date?
    let elements: NSDatePicker.ElementFlags

    final class Coordinator: NSObject {
        var value: MacDatePickerValue
        /// Whether the next update comes from the person's own change, which cannot have changed
        /// the tint: reading the tint costs a drawing, and a step or a drag must not pay for it.
        var wroteBinding = false
        /// Runs the write of the visible month's binding after the update, as SwiftUI takes no
        /// change of its state during one.
        var scheduler = PickerScheduler.timer

        init(value: MacDatePickerValue) {
            self.value = value
        }

        @objc func changed(_ sender: MacDatePickerControl) {
            switch value {
            case .date(let date): write(sender.dateValue, to: date)
            case .optionalDate(let date): write(sender.selectedDate, to: date)
            case .dates(let dates): write(sender.selectedDates, to: dates)
            case .weekOfYear(let week): write(sender.selectedWeekOfYear, to: week)
            case .duration(let seconds, _): write(sender.duration, to: seconds)
            }
        }

        private func write<Value: Equatable>(_ value: Value, to binding: Binding<Value>) {
            guard binding.wrappedValue != value else { return }
            wroteBinding = true
            binding.wrappedValue = value
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(value: value)
    }

    func makeNSView(context: Context) -> MacDatePickerControl {
        let control = MacDatePickerControl(frame: .zero)
        control.target = context.coordinator
        control.action = #selector(Coordinator.changed(_:))
        control.setContentHuggingPriority(.required, for: .horizontal)
        control.setContentHuggingPriority(.required, for: .vertical)
        return control
    }

    func updateNSView(_ control: MacDatePickerControl, context: Context) {
        update(control, coordinator: context.coordinator, environment: context.environment)
    }

    /// One update of the view. An update that the person's own change caused, which wrote the
    /// binding, gives no day rule again and reads no tint.
    func update(_ control: MacDatePickerControl, coordinator: Coordinator, environment: EnvironmentValues) {
        coordinator.value = value
        let byPerson = coordinator.wroteBinding
        let showedMonth = Self.configure(
            control, value: value, minDate: minDate, maxDate: maxDate, elements: elements,
            environment: environment, givesDayRules: !byPerson)
        if showedMonth, let visible = environment.macDatePickerExtensions.visibleDateComponents {
            Self.write(control.visibleDateComponents, to: visible, after: coordinator.scheduler)
        }
        if !byPerson {
            let tint = Self.tint(in: environment)
            if control.tintColor != tint { control.tintColor = tint }
        }
        coordinator.wroteBinding = false
    }

    /// Writes the month that a date set in code showed to the binding of the visible month once
    /// the update ends, so the binding and the grid agree, as `UICalendarView.visibleDateComponents`
    /// does (#169). A binding the app changed in the meantime keeps its value.
    private static func write(
        _ month: DateComponents, to binding: Binding<DateComponents>, after scheduler: PickerScheduler
    ) {
        let stale = binding.wrappedValue
        _ = scheduler.schedule(0, nil) {
            if binding.wrappedValue == stale { binding.wrappedValue = month }
        }
    }

    /// The tint of the environment, as `tint(_:)` set it, or `nil` when it is the accent colour.
    /// SwiftUI has no value to read the tint from, so one point is filled with it and read back.
    static func tint(in environment: EnvironmentValues) -> NSColor? {
        let side: CGFloat = 1
        let sample = Rectangle().fill(.tint).frame(width: side, height: side).environment(\.self, environment)
        // A picture in another space than sRGB gives no tint.
        guard let image = ImageRenderer(content: sample).cgImage, image.colorSpace?.name == CGColorSpace.sRGB,
            let point = NSBitmapImageRep(cgImage: image).colorAt(x: 0, y: 0)
        else { return nil }
        return PickerStyle.Tint.tint(sampled: point, accent: Color.accentColor.resolve(in: environment).cgColor)
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: MacDatePickerControl, context: Context) -> CGSize? {
        nsView.intrinsicContentSize
    }

    /// Copies the SwiftUI arguments and environment to the control. Each property is set only
    /// when it differs, so an unrelated view update redraws nothing. Returns whether the value
    /// set here showed another month in the graphical style.
    @discardableResult
    static func configure(
        _ control: MacDatePickerControl, value: MacDatePickerValue, minDate: Date?, maxDate: Date?,
        elements: NSDatePicker.ElementFlags, environment: EnvironmentValues, givesDayRules: Bool = true
    ) -> Bool {
        let style = value.needsMonth ? .graphical : environment.macDatePickerLook
        if control.datePickerStyle != style.controlStyle { control.datePickerStyle = style.controlStyle }
        if control.presentsCalendarOverlay != style.presentsCalendarOverlay {
            control.presentsCalendarOverlay = style.presentsCalendarOverlay
        }
        let elements = environment.macDatePickerExtensions.elements(elements)
        if control.datePickerElements != elements { control.datePickerElements = elements }
        if control.calendar != environment.calendar { control.calendar = environment.calendar }
        if control.locale != environment.locale { control.locale = environment.locale }
        if control.timeZone != environment.timeZone { control.timeZone = environment.timeZone }
        if control.minDate != minDate { control.minDate = minDate }
        if control.maxDate != maxDate { control.maxDate = maxDate }
        environment.macDatePickerExtensions.apply(to: control, givesDayRules: givesDayRules)
        if control.selectionKind != value.kind { control.selectionKind = value.kind }
        // Read only when the month view exists: a text style never builds it (#61).
        let month = control.madeGraphical.map { _ in control.visibleDateComponents }
        switch value {
        case .date(let date): if control.dateValue != date.wrappedValue { control.dateValue = date.wrappedValue }
        case .optionalDate(let date):
            if control.selectedDate != date.wrappedValue { control.selectedDate = date.wrappedValue }
        case .dates(let dates):
            if control.selectedDates != dates.wrappedValue { control.selectedDates = dates.wrappedValue }
        // The control keeps its day when it is already in the week.
        case .weekOfYear(let week): control.selectedWeekOfYear = week.wrappedValue
        case .duration(let seconds, let longest):
            let longest = longest ?? MacDatePickerControl.defaultMaxDuration
            if control.maxDuration != longest { control.maxDuration = longest }
            if control.duration != seconds.wrappedValue { control.duration = seconds.wrappedValue }
        }
        if control.isEnabled != environment.isEnabled { control.isEnabled = environment.isEnabled }
        configureLook(of: control, environment: environment)
        return control.madeGraphical.map { _ in control.visibleDateComponents } != month
    }

    /// Copies the size, the font, the place of the stepper and the focus ring.
    private static func configureLook(of control: MacDatePickerControl, environment: EnvironmentValues) {
        // As SwiftUI's `DatePicker`: the control size reaches the control, and the text styles take
        // the system font of that size; the graphical style ignores both (#95).
        let size = controlSize(environment.controlSize)
        if control.controlSize != size { control.controlSize = size }
        if control.stepperStandsInField != environment.macDatePickerIsInGroupedForm {
            control.stepperStandsInField = environment.macDatePickerIsInGroupedForm
        }
        // `focusEffectDisabled(_:)` removes the ring, as from a `TextField`.
        let ring: NSFocusRingType = environment.isFocusEffectEnabled ? .default : .none
        if control.focusRingType != ring { control.focusRingType = ring }
        let font = PickerStyle.Font.field(for: size)
        if control.font != font { control.font = font }
    }

    /// The AppKit control size of a SwiftUI one.
    static func controlSize(_ size: ControlSize) -> NSControl.ControlSize {
        switch size {
        case .mini: .mini
        case .small: .small
        case .large: .large
        case .extraLarge: .extraLarge
        default: .regular
        }
    }

    /// The AppKit elements for SwiftUI's components. SwiftUI has no seconds on macOS: the
    /// `macDatePickerSeconds(_:)` modifier adds them.
    static func elements(for components: DatePickerComponents) -> NSDatePicker.ElementFlags {
        var elements: NSDatePicker.ElementFlags = []
        if components.contains(.date) { elements.insert(.yearMonthDay) }
        if components.contains(.hourAndMinute) { elements.insert(.hourMinute) }
        return elements
    }
}
