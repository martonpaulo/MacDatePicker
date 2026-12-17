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
        _ value: MacDatePickerValue, style: MacDatePickerLook = .automatic,
        extensions: MacDatePickerExtensions = MacDatePickerExtensions(), minDate: Date? = nil
    ) -> MacDatePickerControl {
        let control = MacDatePickerControl(frame: .zero)
        // The picker opens on today, which each test sets (#47).
        control.now = { noon }
        control.dateValue = noon
        configure(control, value, style: style, extensions: extensions, minDate: minDate)
        return control
    }

    private static func configure(
        _ control: MacDatePickerControl, _ value: MacDatePickerValue, style: MacDatePickerLook = .automatic,
        extensions: MacDatePickerExtensions = MacDatePickerExtensions(), minDate: Date? = nil
    ) {
        var environment = EnvironmentValues()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        environment.calendar = calendar
        environment.timeZone = .gmt
        environment.macDatePickerLook = style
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

    @Test func theEnvironmentHasEveryExtensionButTheJumpOffByDefault() {
        let extensions = EnvironmentValues().macDatePickerExtensions
        let control = Self.control(.date(.constant(Self.noon)))

        #expect(extensions.minuteInterval == 1 && extensions.roundsToMinuteInterval)
        #expect(extensions.canSelectDate == nil && extensions.dayMark == nil)
        #expect(!extensions.allowsMonthYearJump && !control.allowsMonthYearJump)
        #expect(extensions.isBezeled && !extensions.isBordered)
        #expect(extensions.backgroundColor == nil && extensions.textColor == nil)
        #expect(control.isBezeled && !control.isBordered && !control.drawsBackground)
        #expect(control.textColor == NSDatePicker().textColor && control.tintColor == nil)
        #expect(control.selectionKind == .native && control.datePickerStyle == .textFieldAndStepper)
        #expect(control.minuteInterval == 1 && control.canSelectDate == nil && control.dayMark == nil)
    }

    @Test func theModifiersReachTheControl() {
        var extensions = MacDatePickerExtensions()
        extensions.minuteInterval = 15
        extensions.roundsToMinuteInterval = false
        extensions.allowsMonthYearJump = true
        extensions.canSelectDate = { $0 != Self.noon }
        extensions.dayMark = { _ in .dot() }
        let control = Self.control(.date(.constant(Self.noon)), style: .graphical, extensions: extensions)

        #expect(control.minuteInterval == 15 && !control.roundsToMinuteInterval)
        #expect(control.allowsMonthYearJump)
        #expect(control.canSelectDate != nil && control.dayMark != nil)
        #expect(!control.graphical.monthView.grid.days.contains { $0.mark != .dot })

        // A view without the modifiers takes the rules away again.
        Self.configure(control, .date(.constant(Self.noon)), style: .graphical)
        #expect(control.minuteInterval == 1 && control.canSelectDate == nil && control.dayMark == nil)
    }

    @Test func theFrameAndTheColoursOfAppKitReachTheControlAndGoBack() {
        var look = MacDatePickerExtensions()
        look.isBezeled = false
        look.isBordered = true
        look.backgroundColor = .systemYellow
        look.textColor = .systemRed
        let control = Self.control(.date(.constant(Self.noon)), style: .field, extensions: look)

        #expect(!control.isBezeled && control.isBordered)
        #expect(control.drawsBackground && control.backgroundColor == .systemYellow)
        #expect(control.textColor == .systemRed)

        Self.configure(control, .date(.constant(Self.noon)), style: .field)
        #expect(control.isBezeled && !control.isBordered && !control.drawsBackground)
        #expect(control.textColor == NSDatePicker().textColor)
    }

    @Test func theSelectionFollowsTheTintOfSwiftUI() throws {
        let picker = MacDatePicker("Start", selection: .constant(Self.noon)).macDatePickerStyle(.graphical)

        let plain = try Offscreen.control(hosting: picker).tintColor
        #expect(plain == nil, "\(String(describing: plain))")

        let tinted = try Offscreen.control(hosting: VStack { picker }.tint(Color(red: 1, green: 0, blue: 0)))
        let tint = try #require(tinted.tintColor?.usingColorSpace(.sRGB))
        #expect(tint.redComponent > 0.98 && tint.greenComponent < 0.02 && tint.blueComponent < 0.02, "\(tint)")
        #expect(tinted.graphical.monthView.tint == tinted.tintColor)

        try Snapshot.write(tinted.graphical, named: "graphical-tinted-swiftui")
    }

    @Test func aChangeThePersonMadeDoesNotReadTheTintAgain() {
        let (binding, _) = Self.binding(Self.noon)
        let coordinator = Host.Coordinator(value: .date(binding))
        let control = Self.control(.date(binding))

        coordinator.changed(control)
        #expect(!coordinator.wroteBinding)

        control.dateValue = Self.noon.addingTimeInterval(60)
        coordinator.changed(control)
        #expect(coordinator.wroteBinding)
    }

    @Test func theModifiersAreViewModifiers() {
        _ = MacDatePicker("Start", selection: .constant(Self.noon))
            .macDatePickerMinuteInterval(15)
            .macDatePickerMinuteInterval(5, rounds: false)
            .macDatePickerSelectableDates { $0 > Self.noon }
            .macDatePickerDayMarks { _ in .dot(color: .systemRed, size: .small) }
            .macDatePickerMonthYearJump()
            .macDatePickerBezeled(false)
            .macDatePickerBordered()
            .macDatePickerBackground(.yellow)
            .macDatePickerTextColor(.red)
            .tint(.orange)
    }

    /// https://github.com/martonpaulo/MacDatePicker/issues/20
    @Test func aBorderWithoutABezelNeedsNoOrderOfItsTwoModifiers() throws {
        let picker = MacDatePicker("Date", selection: .constant(Self.noon))
        let documented = try Offscreen.control(hosting: picker.macDatePickerBezeled(false).macDatePickerBordered())
        let reversed = try Offscreen.control(hosting: picker.macDatePickerBordered().macDatePickerBezeled(false))
        let alone = try Offscreen.control(hosting: picker.macDatePickerBordered())
        let plain = try Offscreen.control(hosting: picker.macDatePickerBezeled(false))
        let nothing = try Offscreen.control(hosting: picker.macDatePickerBordered(false))

        for control in [documented, reversed, alone] {
            #expect(control.isBordered && !control.isBezeled)
        }
        #expect(!plain.isBordered && !plain.isBezeled)
        #expect(nothing.isBezeled && !nothing.isBordered)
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

    /// https://github.com/martonpaulo/MacDatePicker/issues/19
    @Test func aBindingOfDaysReadFromTheCalendarMarksEveryDay() {
        // The month of several days opens on today, the test's noon, so the days are of its month
        // in the control's zone (#47).
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let month = calendar.dateComponents([.year, .month], from: Self.noon)
        let days = [8, 9, 24].compactMap {
            calendar.date(from: DateComponents(year: month.year, month: month.month, day: $0))
        }
        let read = days.map { calendar.dateComponents([.era, .year, .month, .day], from: $0) }
        let (binding, _) = Self.binding(Set(read))
        let control = Self.control(.dates(binding), style: .graphical)
        control.layoutSubtreeIfNeeded()

        let marked = control.graphical.monthView.grid.days.filter { $0.rangePosition != nil }.map(\.label)
        #expect(marked == ["8", "9", "24"])
    }

    @Test func anOptionalDateBindsToNoDateAndKeepsItsStyle() {
        let (binding, stored) = Self.binding(Date?.none)
        let control = Self.control(.optionalDate(binding), style: .compact)
        let coordinator = Host.Coordinator(value: .optionalDate(binding))

        #expect(control.selectionKind == .optionalDate && control.datePickerStyle == .textFieldAndStepper)
        #expect(control.selectedDate == nil && control.field.source.isEmpty)
        #expect(Self.control(.optionalDate(binding), style: .graphical).datePickerStyle == .clockAndCalendar)

        // The person fills the field and clears it again, and the binding follows.
        control.target = coordinator
        control.action = #selector(Host.Coordinator.changed(_:))
        _ = NSApplication.shared
        control.field.step(.up)
        #expect(stored() != nil)
        _ = control.field.handle(.forwardDelete)
        #expect(stored() == nil)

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
        _ = MacDatePicker("Due", selection: date)
        _ = MacDatePicker("Due", selection: date, in: Self.noon..., displayedComponents: .date)
        _ = MacDatePicker(selection: date) { Text(verbatim: "Due") }
        _ = MacDatePicker(selection: date, in: ...Self.noon) { Text(verbatim: "Due") }
        _ = MacDatePicker("Week", weekOfYear: week)
        _ = MacDatePicker("Week", weekOfYear: week, in: Self.noon...)
        _ = MacDatePicker(weekOfYear: week) { Text(verbatim: "Week") }
    }
}
