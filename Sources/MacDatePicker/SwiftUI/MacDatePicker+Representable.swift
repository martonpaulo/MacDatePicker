import AppKit
import SwiftUI

extension MacDatePicker {
    /// Hosts the AppKit control and keeps it and the binding equal.
    struct Representable: NSViewRepresentable {
        let selection: Binding<Date>
        let minDate: Date?
        let maxDate: Date?
        let components: Components

        final class Coordinator: NSObject {
            var selection: Binding<Date>

            init(selection: Binding<Date>) {
                self.selection = selection
            }

            @objc func changed(_ sender: MacDatePickerControl) {
                if selection.wrappedValue != sender.dateValue { selection.wrappedValue = sender.dateValue }
            }
        }

        func makeCoordinator() -> Coordinator {
            Coordinator(selection: selection)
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
            context.coordinator.selection = selection
            Self.configure(
                control, date: selection.wrappedValue, minDate: minDate, maxDate: maxDate, components: components,
                environment: context.environment)
        }

        func sizeThatFits(_ proposal: ProposedViewSize, nsView: MacDatePickerControl, context: Context) -> CGSize? {
            nsView.intrinsicContentSize
        }

        /// Copies the SwiftUI arguments and environment to the control. Each property is set only
        /// when it differs, so an unrelated view update redraws nothing.
        static func configure(
            _ control: MacDatePickerControl, date: Date, minDate: Date?, maxDate: Date?, components: Components,
            environment: EnvironmentValues
        ) {
            let style = environment.macDatePickerStyle
            if control.datePickerStyle != style.controlStyle { control.datePickerStyle = style.controlStyle }
            if control.presentsCalendarOverlay != style.presentsCalendarOverlay {
                control.presentsCalendarOverlay = style.presentsCalendarOverlay
            }
            let elements = Self.elements(for: components)
            if control.datePickerElements != elements { control.datePickerElements = elements }
            if control.calendar != environment.calendar { control.calendar = environment.calendar }
            if control.locale != environment.locale { control.locale = environment.locale }
            if control.timeZone != environment.timeZone { control.timeZone = environment.timeZone }
            if control.minDate != minDate { control.minDate = minDate }
            if control.maxDate != maxDate { control.maxDate = maxDate }
            if control.dateValue != date { control.dateValue = date }
            if control.isEnabled != environment.isEnabled { control.isEnabled = environment.isEnabled }
        }

        /// The AppKit elements for SwiftUI's components. SwiftUI has no seconds, so none are shown.
        static func elements(for components: Components) -> NSDatePicker.ElementFlags {
            var elements: NSDatePicker.ElementFlags = []
            if components.contains(.date) { elements.insert(.yearMonthDay) }
            if components.contains(.hourAndMinute) { elements.insert(.hourMinute) }
            return elements
        }
    }
}
