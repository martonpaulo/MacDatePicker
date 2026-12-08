import AppKit
import SwiftUI
import Testing

@testable import MacDatePicker

/// The extensions as SwiftUI gives them: modifiers through the environment, and a binding per
/// selection kind.
@Suite struct SwiftUIExtensionTests {
    private typealias Host = MacDatePickerHost

    private static let noon = Date(timeIntervalSinceReferenceDate: 818_337_600)

    /// A control configured as a picker with the value, in a UTC Gregorian environment.
    private static func control(
        _ value: MacDatePickerValue, style: MacDatePickerStyle = .automatic,
        extensions: MacDatePickerExtensions = MacDatePickerExtensions(), minDate: Date? = nil
    ) -> MacDatePickerControl {
        let control = MacDatePickerControl(frame: .zero)
        configure(control, value, style: style, extensions: extensions, minDate: minDate)
        return control
    }

    private static func configure(
        _ control: MacDatePickerControl, _ value: MacDatePickerValue, style: MacDatePickerStyle = .automatic,
        extensions: MacDatePickerExtensions = MacDatePickerExtensions(), minDate: Date? = nil
    ) {
        var environment = EnvironmentValues()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        environment.calendar = calendar
        environment.timeZone = .gmt
        environment.macDatePickerStyle = style
        environment.macDatePickerExtensions = extensions
        Host.configure(
            control, value: value, minDate: minDate, maxDate: nil, elements: [.yearMonthDay, .hourMinute],
            environment: environment)
    }

    private final class Box<Value> {
        var value: Value
        init(_ value: Value) { self.value = value }
    }

    private static func binding<Value>(_ value: Value) -> (Binding<Value>, () -> Value) {
        let box = Box(value)
        return (Binding(get: { box.value }, set: { box.value = $0 }), { box.value })
    }

    @Test func theEnvironmentHasEveryExtensionOffByDefault() {
        let extensions = EnvironmentValues().macDatePickerExtensions
        let control = Self.control(.date(.constant(Self.noon)))

        #expect(extensions.minuteInterval == 1 && extensions.roundsToMinuteInterval)
        #expect(extensions.canSelectDate == nil && extensions.dayMark == nil)
        #expect(!extensions.allowsMonthYearJump && !extensions.clearsSelectedDateOnSecondClick)
        #expect(control.selectionKind == .native && control.datePickerStyle == .textFieldAndStepper)
        #expect(control.minuteInterval == 1 && control.canSelectDate == nil && control.dayMark == nil)
    }

    @Test func theModifiersReachTheControl() {
        var extensions = MacDatePickerExtensions()
        extensions.minuteInterval = 15
        extensions.roundsToMinuteInterval = false
        extensions.allowsMonthYearJump = true
        extensions.clearsSelectedDateOnSecondClick = true
        extensions.canSelectDate = { $0 != Self.noon }
        extensions.dayMark = { _ in .dot() }
        let control = Self.control(.date(.constant(Self.noon)), style: .graphical, extensions: extensions)

        #expect(control.minuteInterval == 15 && !control.roundsToMinuteInterval)
        #expect(control.allowsMonthYearJump && control.clearsSelectedDateOnSecondClick)
        #expect(control.canSelectDate != nil && control.dayMark != nil)
        #expect(!control.graphical.monthView.grid.days.contains { $0.mark != .dot })

        // A view without the modifiers takes the rules away again.
        Self.configure(control, .date(.constant(Self.noon)), style: .graphical)
        #expect(control.minuteInterval == 1 && control.canSelectDate == nil && control.dayMark == nil)
    }

    @Test func theModifiersAreViewModifiers() {
        _ = MacDatePicker("Start", selection: .constant(Self.noon))
            .macDatePickerMinuteInterval(15)
            .macDatePickerMinuteInterval(5, rounds: false)
            .macDatePickerSelectableDates { $0 > Self.noon }
            .macDatePickerDayMarks { _ in .dot(color: .systemRed, size: .small) }
            .macDatePickerMonthYearJump()
            .macDatePickerClearsOnSecondClick()
    }

    @Test func severalDaysBindToASetAndShowTheMonthInEveryStyle() {
        let day = DateComponents(era: 1, year: 2026, month: 12, day: 8)
        let (binding, stored) = Self.binding(Set([day]))
        let control = Self.control(.dates(binding), style: .field)
        let coordinator = Host.Coordinator(value: .dates(binding))

        #expect(control.selectionKind == .multipleDates)
        #expect(control.datePickerStyle == .clockAndCalendar)
        #expect(control.selectedDates == [day])

        control.selectedDates = []
        coordinator.changed(control)
        #expect(stored().isEmpty)
    }

    @Test func anOptionalDateBindsToNoDate() {
        let (binding, stored) = Self.binding(Date?.none)
        let control = Self.control(.optionalDate(binding), style: .compact)
        let coordinator = Host.Coordinator(value: .optionalDate(binding))

        #expect(control.selectionKind == .optionalDate && control.datePickerStyle == .clockAndCalendar)
        #expect(control.selectedDate == nil)

        control.selectedDate = Self.noon
        coordinator.changed(control)
        #expect(stored() == Self.noon)
    }

    @Test func aWeekBindsToItsComponents() {
        let (binding, stored) = Self.binding(DateComponents(year: 2026, month: 12, day: 17))
        let control = Self.control(.weekOfYear(binding))
        let coordinator = Host.Coordinator(value: .weekOfYear(binding))

        #expect(control.selectionKind == .weekOfYear && control.datePickerStyle == .clockAndCalendar)
        #expect(control.selectedWeekOfYear.weekOfYear == 51)

        coordinator.changed(control)
        #expect(stored().weekOfYear == 51 && stored().yearForWeekOfYear == 2026)
    }

    @Test func aCountdownBindsToSecondsAndKeepsTheStyle() {
        let (binding, stored) = Self.binding(TimeInterval(5400))
        let control = Self.control(.countDownDuration(binding), style: .field)
        let coordinator = Host.Coordinator(value: .countDownDuration(binding))

        #expect(control.selectionKind == .countDownTimer && control.datePickerStyle == .textField)
        #expect(control.countDownDuration == 5400)

        control.countDownDuration = 3600
        coordinator.changed(control)
        #expect(stored() == 3600)
    }

    @Test func aRangeThatEndsBeforeItsUpperBoundAllowsNoInstantOfIt() throws {
        let end = Self.noon.addingTimeInterval(86400)

        #expect((Self.noon..<end).datePickerLimits.earliest == Self.noon)
        #expect(try #require((Self.noon..<end).datePickerLimits.latest) < end)
        #expect(try #require((..<end).datePickerLimits.latest) > end.addingTimeInterval(-1))
        #expect((..<end).datePickerLimits.earliest == nil)
    }

    @Test func everyInitializerOfMultiDatePickerHasItsTwin() {
        let days = Binding.constant(Set<DateComponents>())
        let end = Self.noon.addingTimeInterval(86400)
        _ = MacMultiDatePicker("Days", selection: days)
        _ = MacMultiDatePicker("Days", selection: days, in: Self.noon..<end)
        _ = MacMultiDatePicker("Days", selection: days, in: Self.noon...)
        _ = MacMultiDatePicker("Days", selection: days, in: ..<end)
        _ = MacMultiDatePicker(String("Days"), selection: days)
        _ = MacMultiDatePicker(String("Days"), selection: days, in: Self.noon..<end)
        _ = MacMultiDatePicker(selection: days) { Text(verbatim: "Days") }
        _ = MacMultiDatePicker(selection: days, in: Self.noon...) { Text(verbatim: "Days") }
    }

    @Test func theOtherKindsHaveTheirInitializers() {
        let date = Binding.constant(Date?.none)
        let week = Binding.constant(DateComponents(weekOfYear: 51, yearForWeekOfYear: 2026))
        let seconds = Binding.constant(TimeInterval(600))
        _ = MacDatePicker("Due", selection: date)
        _ = MacDatePicker("Due", selection: date, in: Self.noon..., displayedComponents: .date)
        _ = MacDatePicker(selection: date) { Text(verbatim: "Due") }
        _ = MacDatePicker(selection: date, in: ...Self.noon) { Text(verbatim: "Due") }
        _ = MacDatePicker("Week", weekOfYear: week)
        _ = MacDatePicker("Week", weekOfYear: week, in: Self.noon...)
        _ = MacDatePicker(weekOfYear: week) { Text(verbatim: "Week") }
        _ = MacDatePicker("Timer", countDownDuration: seconds)
        _ = MacDatePicker(countDownDuration: seconds) { Text(verbatim: "Timer") }
    }
}
