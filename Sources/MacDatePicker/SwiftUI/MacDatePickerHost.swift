import AppKit
import SwiftUI

/// What a SwiftUI picker binds to: the date of `DatePicker`, or the value of one of the selection
/// kinds that the iOS controls have.
enum MacDatePickerValue {
    case date(Binding<Date>)
    case optionalDate(Binding<Date?>)
    case dates(Binding<Set<DateComponents>>)
    case weekOfYear(Binding<DateComponents>)
    case countDownDuration(Binding<TimeInterval>)

    var kind: MacDatePickerSelectionKind {
        switch self {
        case .date: .native
        case .optionalDate: .optionalDate
        case .dates: .multipleDates
        case .weekOfYear: .weekOfYear
        case .countDownDuration: .countDownTimer
        }
    }

    /// Whether only the month can show the value, so the picker is graphical in every style.
    var needsMonth: Bool { kind != .native && kind != .countDownTimer }
}

/// Hosts the AppKit control and keeps it and the binding equal.
struct MacDatePickerHost: NSViewRepresentable {
    let value: MacDatePickerValue
    let minDate: Date?
    let maxDate: Date?
    let elements: NSDatePicker.ElementFlags

    final class Coordinator: NSObject {
        var value: MacDatePickerValue

        init(value: MacDatePickerValue) {
            self.value = value
        }

        @objc func changed(_ sender: MacDatePickerControl) {
            switch value {
            case .date(let date): Self.write(sender.dateValue, to: date)
            case .optionalDate(let date): Self.write(sender.selectedDate, to: date)
            case .dates(let dates): Self.write(sender.selectedDates, to: dates)
            case .weekOfYear(let week): Self.write(sender.selectedWeekOfYear, to: week)
            case .countDownDuration(let duration): Self.write(sender.countDownDuration, to: duration)
            }
        }

        private static func write<Value: Equatable>(_ value: Value, to binding: Binding<Value>) {
            if binding.wrappedValue != value { binding.wrappedValue = value }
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
        context.coordinator.value = value
        Self.configure(
            control, value: value, minDate: minDate, maxDate: maxDate, elements: elements,
            environment: context.environment)
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: MacDatePickerControl, context: Context) -> CGSize? {
        nsView.intrinsicContentSize
    }

    /// Copies the SwiftUI arguments and environment to the control. Each property is set only
    /// when it differs, so an unrelated view update redraws nothing.
    static func configure(
        _ control: MacDatePickerControl, value: MacDatePickerValue, minDate: Date?, maxDate: Date?,
        elements: NSDatePicker.ElementFlags, environment: EnvironmentValues
    ) {
        let style = value.needsMonth ? .graphical : environment.macDatePickerStyle
        if control.datePickerStyle != style.controlStyle { control.datePickerStyle = style.controlStyle }
        if control.presentsCalendarOverlay != style.presentsCalendarOverlay {
            control.presentsCalendarOverlay = style.presentsCalendarOverlay
        }
        if control.datePickerElements != elements { control.datePickerElements = elements }
        if control.calendar != environment.calendar { control.calendar = environment.calendar }
        if control.locale != environment.locale { control.locale = environment.locale }
        if control.timeZone != environment.timeZone { control.timeZone = environment.timeZone }
        if control.minDate != minDate { control.minDate = minDate }
        if control.maxDate != maxDate { control.maxDate = maxDate }
        environment.macDatePickerExtensions.apply(to: control)
        if control.selectionKind != value.kind { control.selectionKind = value.kind }
        switch value {
        case .date(let date): if control.dateValue != date.wrappedValue { control.dateValue = date.wrappedValue }
        case .optionalDate(let date):
            if control.selectedDate != date.wrappedValue { control.selectedDate = date.wrappedValue }
        case .dates(let dates):
            if control.selectedDates != dates.wrappedValue { control.selectedDates = dates.wrappedValue }
        // The control keeps its day when it is already in the week.
        case .weekOfYear(let week): control.selectedWeekOfYear = week.wrappedValue
        case .countDownDuration(let duration):
            if control.countDownDuration != duration.wrappedValue { control.countDownDuration = duration.wrappedValue }
        }
        if control.isEnabled != environment.isEnabled { control.isEnabled = environment.isEnabled }
    }

    /// The AppKit elements for SwiftUI's components. SwiftUI has no seconds, so none are shown.
    static func elements(for components: DatePickerComponents) -> NSDatePicker.ElementFlags {
        var elements: NSDatePicker.ElementFlags = []
        if components.contains(.date) { elements.insert(.yearMonthDay) }
        if components.contains(.hourAndMinute) { elements.insert(.hourMinute) }
        return elements
    }
}
