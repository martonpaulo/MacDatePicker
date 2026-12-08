import AppKit
import SwiftUI
import Testing

@testable import MacDatePicker

@Suite struct MacDatePickerSwiftUITests {
    private typealias Host = MacDatePickerHost

    private static let noon = Date(timeIntervalSinceReferenceDate: 818_337_600)

    @Test func theComponentsMapToTheNativeElements() {
        #expect(Host.elements(for: .date) == .yearMonthDay)
        #expect(Host.elements(for: .hourAndMinute) == .hourMinute)
        #expect(Host.elements(for: [.date, .hourAndMinute]) == [.yearMonthDay, .hourMinute])
    }

    @Test func theArgumentsAndTheEnvironmentReachTheControl() throws {
        let control = MacDatePickerControl(frame: .zero)
        var environment = EnvironmentValues()
        environment.locale = Locale(identifier: "pt_BR")
        environment.timeZone = try #require(TimeZone(identifier: "America/Sao_Paulo"))
        environment.isEnabled = false

        Host.configure(
            control, value: .date(.constant(Self.noon)), minDate: Self.noon.addingTimeInterval(60), maxDate: nil,
            elements: Host.elements(for: .date), environment: environment)

        #expect(control.datePickerElements == .yearMonthDay)
        #expect(control.locale?.identifier == "pt_BR")
        #expect(control.timeZone?.identifier == "America/Sao_Paulo")
        #expect(control.dateValue == Self.noon.addingTimeInterval(60))
        #expect(!control.isEnabled)
    }

    @Test(arguments: [
        (MacDatePickerLook.automatic, NSDatePicker.Style.textFieldAndStepper, false),
        (.stepperField, .textFieldAndStepper, false),
        (.field, .textField, false),
        (.compact, .textFieldAndStepper, true),
        (.graphical, .clockAndCalendar, false),
    ])
    func eachLookReachesTheControl(style: MacDatePickerLook, expected: NSDatePicker.Style, overlay: Bool) {
        let control = MacDatePickerControl(frame: .zero)
        var environment = EnvironmentValues()
        environment.macDatePickerLook = style

        Host.configure(
            control, value: .date(.constant(Self.noon)), minDate: nil, maxDate: nil, elements: .yearMonthDay,
            environment: environment)

        #expect(control.datePickerStyle == expected)
        #expect(control.presentsCalendarOverlay == overlay)
    }

    @Test func theDefaultStyleIsTheNativeDefaultOnTheMac() {
        #expect(EnvironmentValues().macDatePickerStyle is MacDefaultDatePickerStyle)
        #expect(EnvironmentValues().macDatePickerLook == .automatic)
        #expect(MacDatePickerLook.automatic.controlStyle == NSDatePicker(frame: .zero).datePickerStyle)
    }

    @Test func aChangeInTheControlWritesTheBinding() {
        var stored = Self.noon
        let binding = Binding(get: { stored }, set: { stored = $0 })
        let coordinator = Host.Coordinator(value: .date(binding))
        let control = MacDatePickerControl(frame: .zero)
        control.dateValue = Self.noon.addingTimeInterval(3600)

        coordinator.changed(control)

        #expect(stored == Self.noon.addingTimeInterval(3600))
    }

    @Test func everyInitializerOfTheNativePickerHasItsTwin() {
        var date = Self.noon
        let binding = Binding(get: { date }, set: { date = $0 })
        _ = MacDatePicker("Start", selection: binding)
        _ = MacDatePicker("Start", selection: binding, in: Self.noon...Self.noon.addingTimeInterval(60))
        _ = MacDatePicker("Start", selection: binding, in: Self.noon..., displayedComponents: .date)
        _ = MacDatePicker("Start", selection: binding, in: ...Self.noon, displayedComponents: .hourAndMinute)
        _ = MacDatePicker(String("Start"), selection: binding)
        _ = MacDatePicker(selection: binding) { Text(verbatim: "Start") }
        _ = MacDatePicker(selection: binding, in: Self.noon...) { Text(verbatim: "Start") }
    }
}
