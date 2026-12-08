import AppKit
import SwiftUI
import Testing

@testable import MacDatePicker

/// Seconds in the SwiftUI form: `DatePickerComponents` has none on macOS, so a modifier asks for
/// them, and the control shows and edits them as its native elements do.
@Suite struct SwiftUISecondsTests {
    private typealias Host = MacDatePickerHost

    /// 17 December 2026, 15:30:20 UTC.
    private static let afternoon = FieldHarness.date(2026, 12, 17)

    private final class Box {
        var date = SwiftUISecondsTests.afternoon
    }

    /// A picker of a date and a time in a UTC Gregorian `en_US` environment.
    private static func picker(
        _ selection: Binding<Date>, components: DatePickerComponents = [.date, .hourAndMinute]
    ) -> some View {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return MacDatePicker(selection: selection, displayedComponents: components) { EmptyView() }
            .environment(\.calendar, calendar)
            .environment(\.locale, Locale(identifier: "en_US"))
            .environment(\.timeZone, .gmt)
    }

    @Test func theSecondsJoinTheTimeAndNeverADateAlone() {
        var extensions = MacDatePickerExtensions()
        #expect(!extensions.showsSeconds && !EnvironmentValues().macDatePickerExtensions.showsSeconds)
        #expect(extensions.elements([.yearMonthDay, .hourMinute]) == [.yearMonthDay, .hourMinute])

        extensions.showsSeconds = true
        #expect(extensions.elements(Host.elements(for: .hourAndMinute)) == .hourMinuteSecond)
        #expect(
            extensions.elements(Host.elements(for: [.date, .hourAndMinute])) == [.yearMonthDay, .hourMinuteSecond])
        #expect(extensions.elements(Host.elements(for: .date)) == .yearMonthDay)
    }

    @Test func theModifierReachesTheControlAndGoesBack() throws {
        let plain = try Offscreen.control(hosting: Self.picker(.constant(Self.afternoon)))
        let seconds = try Offscreen.control(hosting: Self.picker(.constant(Self.afternoon)).macDatePickerSeconds())
        let off = try Offscreen.control(
            hosting: Self.picker(.constant(Self.afternoon)).macDatePickerSeconds(false).macDatePickerSeconds())
        let dateAlone = try Offscreen.control(
            hosting: Self.picker(.constant(Self.afternoon), components: .date).macDatePickerSeconds())

        #expect(plain.datePickerElements == [.yearMonthDay, .hourMinute])
        #expect(!plain.field.segments.fields.contains(.second))
        #expect(seconds.datePickerElements == [.yearMonthDay, .hourMinuteSecond])
        #expect(seconds.field.segments.fields.contains(.second))
        #expect(seconds.intrinsicContentSize.width > plain.intrinsicContentSize.width)
        // The modifier nearest to the picker decides, as for every environment value.
        #expect(off.datePickerElements == plain.datePickerElements)
        #expect(dateAlone.datePickerElements == .yearMonthDay)
    }

    @Test func aStepOfTheSecondsWritesTheBinding() throws {
        let box = Box()
        let binding = Binding(get: { box.date }, set: { box.date = $0 })
        let control = try Offscreen.control(hosting: Self.picker(binding).macDatePickerSeconds())
        _ = NSApplication.shared

        control.field.select(.second)
        control.field.step(.up)
        #expect(box.date == Self.afternoon.addingTimeInterval(1))

        control.field.step(.down)
        control.field.step(.down)
        #expect(box.date == Self.afternoon.addingTimeInterval(-1))
    }

    @Test(arguments: [false, true])
    func thePickerWithSecondsIsDrawn(dark: Bool) throws {
        let suffix = dark ? "-dark" : ""
        let picker = Self.picker(.constant(Self.afternoon)).macDatePickerSeconds()
        let field = try Offscreen.control(hosting: picker)
        let graphical = try Offscreen.control(hosting: picker.macDatePickerStyle(.graphical))

        #expect(graphical.graphical.clockView.model.showsSeconds)
        try Snapshot.write(field, named: "swiftui-seconds-field\(suffix)", dark: dark)
        try Snapshot.write(graphical, named: "swiftui-seconds-graphical\(suffix)", dark: dark)
    }
}
