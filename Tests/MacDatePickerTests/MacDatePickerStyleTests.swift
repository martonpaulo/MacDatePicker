import AppKit
import SwiftUI
import Testing

@testable import MacDatePicker

/// The styles as types, as SwiftUI's `DatePickerStyle`: the five system styles, their short
/// names, and a style of the app's own.
@Suite struct MacDatePickerStyleTests {
    private static let noon = Date(timeIntervalSinceReferenceDate: 818_337_600)

    private static func picker() -> MacDatePicker<Text> {
        MacDatePicker("Start", selection: .constant(noon), displayedComponents: .date)
    }

    @Test func eachSystemStyleReachesTheControlByItsShortNameAndByItsType() throws {
        func control(_ style: some MacDatePickerStyle) throws -> MacDatePickerControl {
            try Offscreen.control(hosting: Self.picker().macDatePickerStyle(style))
        }
        let field = [try control(.field), try control(MacFieldDatePickerStyle())]
        let stepper = [
            try control(.automatic), try control(MacDefaultDatePickerStyle()), try control(.stepperField),
            try control(MacStepperFieldDatePickerStyle()), try Offscreen.control(hosting: Self.picker()),
        ]
        let compact = [try control(.compact), try control(MacCompactDatePickerStyle())]
        let graphical = [try control(.graphical), try control(MacGraphicalDatePickerStyle())]

        #expect(field.allSatisfy { $0.datePickerStyle == .textField && $0.presentsCalendarOverlay })
        #expect(stepper.allSatisfy { $0.datePickerStyle == .textFieldAndStepper && $0.presentsCalendarOverlay })
        #expect(compact.allSatisfy { $0.datePickerStyle == .textFieldAndStepper && $0.presentsCalendarOverlay })
        #expect(graphical.allSatisfy { $0.datePickerStyle == .clockAndCalendar && !$0.presentsCalendarOverlay })
    }

    /// The native styles were read on macOS 27 from the `NSDatePicker` that SwiftUI makes: the
    /// compact style is a field with a stepper
    /// (https://github.com/martonpaulo/MacDatePicker/issues/21), and each text style has the
    /// calendar overlay on (https://github.com/martonpaulo/MacDatePicker/issues/31).
    @Test func eachSystemStyleMakesTheControlStyleOfTheNativeStyle() throws {
        /// The control style and whether the calendar overlay is on.
        struct Made: Equatable {
            let style: NSDatePicker.Style
            let presentsCalendarOverlay: Bool
        }
        func native(_ style: some DatePickerStyle) throws -> Made {
            let host = NSHostingView(
                rootView: DatePicker("Date", selection: .constant(Self.noon)).datePickerStyle(style))
            host.frame = CGRect(x: 0, y: 0, width: 300, height: 300)
            _ = Offscreen.window(holding: host)
            host.layoutSubtreeIfNeeded()
            func find(in view: NSView) -> NSDatePicker? {
                (view as? NSDatePicker) ?? view.subviews.lazy.compactMap(find).first
            }
            let picker = try #require(find(in: host))
            return Made(style: picker.datePickerStyle, presentsCalendarOverlay: picker.presentsCalendarOverlay)
        }
        func ours(_ style: some MacDatePickerStyle) throws -> Made {
            let control = try Offscreen.control(hosting: Self.picker().macDatePickerStyle(style))
            return Made(style: control.datePickerStyle, presentsCalendarOverlay: control.presentsCalendarOverlay)
        }

        #expect(try ours(.automatic) == native(.automatic))
        #expect(try ours(.field) == native(.field))
        #expect(try ours(.stepperField) == native(.stepperField))
        #expect(try ours(.compact) == native(.compact))
        #expect(try ours(.graphical) == native(.graphical))
        #expect(try native(.compact) == Made(style: .textFieldAndStepper, presentsCalendarOverlay: true))
        #expect(try native(.field) == Made(style: .textField, presentsCalendarOverlay: true))
    }

    @Test func theStyleNearestToThePickerDecides() throws {
        let control = try Offscreen.control(
            hosting: VStack { Self.picker().macDatePickerStyle(.graphical) }.macDatePickerStyle(.field))
        #expect(control.datePickerStyle == .clockAndCalendar)
    }

    /// What a style of the app's own was given.
    private final class Seen {
        var configuration: MacDatePickerStyleConfiguration?
    }

    /// A style of an app's own: it frames the system calendar and keeps what it was given.
    private struct Framed: MacDatePickerStyle {
        let seen: Seen

        func makeBody(configuration: Configuration) -> some View {
            seen.configuration = configuration
            return VStack {
                configuration.label
                MacGraphicalDatePickerStyle().makeBody(configuration: configuration).labelsHidden()
            }
        }
    }

    /// A style with no control of the package at all.
    private struct Words: MacDatePickerStyle {
        func makeBody(configuration: Configuration) -> some View {
            Text(configuration.selection, style: .date)
        }
    }

    @Test func aStyleOfTheAppsOwnIsGivenTheLabelTheBindingAndTheLimits() throws {
        final class Box { var date = MacDatePickerStyleTests.noon }
        let box = Box()
        let seen = Seen()
        let earliest = Self.noon.addingTimeInterval(-86400)
        let picker = MacDatePicker(
            "Start", selection: Binding(get: { box.date }, set: { box.date = $0 }), in: earliest...,
            displayedComponents: .hourAndMinute)

        let control = try Offscreen.control(hosting: picker.macDatePickerStyle(Framed(seen: seen)))

        let configuration = try #require(seen.configuration)
        #expect(configuration.selection == Self.noon)
        #expect(configuration.minimumDate == earliest && configuration.maximumDate == nil)
        #expect(configuration.displayedComponents == .hourAndMinute)
        // The style placed the system calendar, which shows what the configuration holds.
        #expect(control.datePickerStyle == .clockAndCalendar && control.datePickerElements == .hourMinute)
        #expect(control.minDate == earliest && control.dateValue == Self.noon)

        configuration.selection = Self.noon.addingTimeInterval(60)
        #expect(box.date == Self.noon.addingTimeInterval(60))
    }

    @Test func aStyleCanDrawThePickerWithoutTheControl() {
        let host = NSHostingView(rootView: Self.picker().macDatePickerStyle(Words()))

        #expect(Offscreen.controlIfAny(hosting: Self.picker().macDatePickerStyle(Words())) == nil)
        #expect(Offscreen.controlIfAny(hosting: Self.picker()) != nil)
        #expect(host.fittingSize.width > 0)
    }

    @Test func aStyleReadsOneDateFromEveryKindOfPicker() throws {
        final class Box {
            var date: Date?
            var week = DateComponents(weekOfYear: 51, yearForWeekOfYear: 2026)
        }
        let box = Box()
        let optional = MacDatePickerValue.optionalDate(Binding(get: { box.date }, set: { box.date = $0 }))
        let week = MacDatePickerValue.weekOfYear(Binding(get: { box.week }, set: { box.week = $0 }))

        // No date reads the present instant, and a date written fills it.
        #expect(abs(optional.date.wrappedValue.timeIntervalSinceNow) < 60)
        optional.date.wrappedValue = Self.noon
        #expect(box.date == Self.noon && optional.date.wrappedValue == Self.noon)

        let first = try #require(Calendar.current.date(from: box.week))
        #expect(week.date.wrappedValue == first)
        week.date.wrappedValue = first.addingTimeInterval(8 * 86400)
        #expect(box.week.weekOfYear == 52 && box.week.yearForWeekOfYear == 2026)
    }

    @Test func aWeekAndSeveralDaysShowTheMonthInEveryStyle() throws {
        let week = Binding.constant(DateComponents(weekOfYear: 51, yearForWeekOfYear: 2026))
        let days = Binding.constant(Set<DateComponents>())

        let weekControl = try Offscreen.control(
            hosting: MacDatePicker("Week", weekOfYear: week).macDatePickerStyle(.field))
        let daysControl = try Offscreen.control(
            hosting: MacMultiDatePicker("Days", selection: days).macDatePickerStyle(Words()))

        #expect(weekControl.datePickerStyle == .clockAndCalendar && weekControl.selectionKind == .weekOfYear)
        // Several days have no style, as `MultiDatePicker`: a style of the app's own is not asked.
        #expect(daysControl.datePickerStyle == .clockAndCalendar && daysControl.selectionKind == .multipleDates)
    }

    @Test(arguments: [false, true])
    func theSystemStylesAreDrawn(dark: Bool) throws {
        let suffix = dark ? "-dark" : ""
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        func control(_ style: some MacDatePickerStyle) throws -> MacDatePickerControl {
            try Offscreen.control(
                hosting: MacDatePicker("Start", selection: .constant(FieldHarness.date(2026, 12, 17)))
                    .macDatePickerStyle(style)
                    .environment(\.calendar, calendar).environment(\.timeZone, .gmt)
                    .environment(\.locale, Locale(identifier: "en_US")))
        }
        try Snapshot.write(try control(.automatic), named: "style-automatic\(suffix)", dark: dark)
        try Snapshot.write(try control(.field), named: "style-field\(suffix)", dark: dark)
        try Snapshot.write(try control(.stepperField), named: "style-stepper-field\(suffix)", dark: dark)
        try Snapshot.write(try control(.compact), named: "style-compact\(suffix)", dark: dark)
        try Snapshot.write(try control(.graphical), named: "style-graphical\(suffix)", dark: dark)
    }
}
