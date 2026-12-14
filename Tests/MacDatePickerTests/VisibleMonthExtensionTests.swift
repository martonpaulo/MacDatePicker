import AppKit
import SwiftUI
import Testing

@testable import MacDatePicker

/// The visible month, as `UICalendarView.visibleDateComponents`: read and set in code, kept inside
/// the limits, and told when the person shows another month
/// ([#100](https://github.com/martonpaulo/MacDatePicker/issues/100)).
@Suite struct VisibleMonthExtensionTests {
    private typealias Harness = FieldHarness

    /// The graphical style, on 17 December 2026 at 15:30:20 UTC.
    private static func harness() -> Harness {
        let harness = Harness(.yearMonthDay)
        harness.control.datePickerStyle = .clockAndCalendar
        harness.control.layoutSubtreeIfNeeded()
        harness.reset()
        return harness
    }

    private static func month(_ year: Int, _ month: Int) -> DateComponents {
        DateComponents(year: year, month: month)
    }

    /// The months the app was told of, as era, year and month.
    private final class Record {
        var months: [[Int?]] = []
    }

    private final class Box {
        var components: DateComponents

        init(_ components: DateComponents) { self.components = components }
    }

    private static func told(by control: MacDatePickerControl) -> Record {
        let record = Record()
        control.visibleDateComponentsDidChange = { record.months.append([$0.era, $0.year, $0.month]) }
        return record
    }

    /// The era, year and month the control reads.
    private static func shown(_ control: MacDatePickerControl) -> [Int?] {
        let components = control.visibleDateComponents
        return [components.era, components.year, components.month]
    }

    @Test func theVisibleMonthIsTheMonthOfTheSelectionAtFirst() {
        let control = Self.harness().control

        #expect(Self.shown(control) == [1, 2026, 12])
        #expect(control.visibleDateComponents.calendar?.identifier == .gregorian)
        #expect(control.visibleDateComponents.day == nil)
    }

    @Test func aMonthSetInCodeIsShownAndKeepsTheSelection() {
        let harness = Self.harness()
        let selected = harness.control.dateValue

        harness.control.visibleDateComponents = DateComponents(year: 2027, month: 3, day: 31)

        #expect(Self.shown(harness.control) == [1, 2027, 3])
        #expect(harness.control.graphical.monthView.model.displayedMonth == Harness.date(2027, 3, 1, 0, 0, 0))
        #expect(harness.control.dateValue == selected)
        #expect(harness.receiver.actions == 0)
    }

    @Test func aMonthOutsideTheLimitsShowsTheNearestAllowedMonth() {
        let control = Self.harness().control
        control.minDate = Harness.date(2026, 12, 10)
        control.maxDate = Harness.date(2027, 2, 10)

        control.visibleDateComponents = Self.month(2027, 6)
        #expect(Self.shown(control) == [1, 2027, 2])

        control.visibleDateComponents = Self.month(2025, 1)
        #expect(Self.shown(control) == [1, 2026, 12])
    }

    @Test func newLimitsThatLeaveTheVisibleMonthOutsideMoveIt() {
        let control = Self.harness().control
        control.visibleDateComponents = Self.month(2027, 3)

        control.maxDate = Harness.date(2027, 1, 20)

        #expect(Self.shown(control) == [1, 2027, 1])
    }

    @Test func componentsWithNoMonthAndAMonthOfAnotherCalendar() {
        let control = Self.harness().control
        var tevet = DateComponents(year: 5787, month: 4, day: 7)
        tevet.calendar = Calendar(identifier: .hebrew)

        control.visibleDateComponents = DateComponents(year: 2027)
        #expect(Self.shown(control) == [1, 2026, 12])

        control.visibleDateComponents = Self.month(2027, 5)
        control.visibleDateComponents = tevet
        #expect(Self.shown(control) == [1, 2026, 12])
    }

    @Test func onlyAMonthThePersonShowsIsTold() {
        let harness = Self.harness()
        let told = Self.told(by: harness.control)

        harness.control.visibleDateComponents = Self.month(2027, 3)
        harness.control.dateValue = Harness.date(2027, 8, 4)
        #expect(told.months.isEmpty)

        harness.control.graphical.monthView.navigate(.next)
        harness.control.graphical.monthView.navigate(.previous)
        #expect(told.months == [[1, 2027, 9], [1, 2027, 8]])
        #expect(harness.receiver.actions == 0)
    }

    @Test func aDayThePersonPicksInAnotherMonthTellsThatMonth() throws {
        let harness = Self.harness()
        let told = Self.told(by: harness.control)
        let month = harness.control.graphical.monthView
        // The grid of December 2026 ends with days of January 2027.
        let january = try #require(month.grid.days.last?.date)

        month.select(january...january)

        #expect(told.months == [[1, 2027, 1]])
        #expect(harness.receiver.actions == 1)
    }

    @Test func theSwiftUIBindingSetsTheMonthAndIsWrittenByThePerson() {
        let harness = Self.harness()
        let stored = Box(Self.month(2027, 4))
        let binding = Binding(get: { stored.components }, set: { stored.components = $0 })
        var extensions = MacDatePickerExtensions()
        extensions.visibleDateComponents = binding

        extensions.apply(to: harness.control)
        #expect(Self.shown(harness.control) == [1, 2027, 4])

        harness.control.graphical.monthView.navigate(.next)
        #expect([stored.components.era, stored.components.year, stored.components.month] == [1, 2027, 5])

        MacDatePickerExtensions().apply(to: harness.control)
        #expect(harness.control.visibleDateComponentsDidChange == nil)
    }

    /// A SwiftUI picker of the graphical style whose date and visible month are bound, updated as
    /// SwiftUI updates it, with the late work of its host run when a test chooses.
    @MainActor private final class Bound {
        var date = Harness.date(2026, 12, 17)
        let visible = Box(VisibleMonthExtensionTests.month(2026, 12))
        let time = ManualScheduler()
        let control = MacDatePickerControl(frame: .zero)
        private var host: MacDatePickerHost?
        private var coordinator: MacDatePickerHost.Coordinator?
        private var environment = EnvironmentValues()

        init() {
            // A control sends its action through the application object, which a test must create.
            _ = NSApplication.shared
            var extensions = MacDatePickerExtensions()
            extensions.visibleDateComponents = Binding(
                get: { self.visible.components }, set: { self.visible.components = $0 })
            environment.calendar = FieldHarness(.yearMonthDay).calendar
            environment.timeZone = .gmt
            environment.locale = Locale(identifier: "en_US")
            environment.macDatePickerLook = .graphical
            environment.macDatePickerExtensions = extensions
            let host = MacDatePickerHost(
                value: .date(Binding(get: { self.date }, set: { self.date = $0 })), minDate: nil, maxDate: nil,
                elements: .yearMonthDay)
            let coordinator = host.makeCoordinator()
            coordinator.scheduler = time.scheduler
            control.target = coordinator
            control.action = #selector(MacDatePickerHost.Coordinator.changed(_:))
            self.host = host
            self.coordinator = coordinator
            update()
        }

        func update() {
            guard let host, let coordinator else { return }
            host.update(control, coordinator: coordinator, environment: environment)
        }

        /// The era, year and month the binding holds.
        var bound: [Int?] { [visible.components.era, visible.components.year, visible.components.month] }
    }

    /// The app selects a day of another month: the grid shows that month, the binding is written
    /// with it once the update ends, and updates that change nothing leave both there
    /// ([#169](https://github.com/martonpaulo/MacDatePicker/issues/169)).
    @Test func aDateTheAppSetsInAnotherMonthWritesTheBindingAndStays() {
        let picker = Bound()
        #expect(Self.shown(picker.control) == [1, 2026, 12])
        #expect(picker.time.delays.isEmpty)

        picker.date = Harness.date(2027, 3, 10)
        picker.update()
        picker.update()
        #expect(Self.shown(picker.control) == [1, 2027, 3])

        picker.time.fire()
        picker.update()
        #expect(Self.shown(picker.control) == [1, 2027, 3])
        #expect(picker.bound == [1, 2027, 3])
        #expect(picker.control.dateValue == Harness.date(2027, 3, 10))
        #expect(picker.time.delays.isEmpty)
    }

    /// A month the app binds before the late write runs is the one shown and kept.
    @Test func aMonthTheAppBindsBeforeTheLateWriteWins() {
        let picker = Bound()

        picker.date = Harness.date(2027, 3, 10)
        picker.update()
        picker.visible.components = Self.month(2027, 6)
        picker.time.fire()
        picker.update()

        #expect(Self.shown(picker.control) == [1, 2027, 6])
        #expect(picker.bound == [nil, 2027, 6])
    }
}
