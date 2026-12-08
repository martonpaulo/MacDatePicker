import AppKit
import MacDatePickerKit
import SwiftUI
import Testing

@testable import MacDatePicker

/// What an update of the SwiftUI view costs: the update that the person's own change causes asks
/// the app's day rules nothing again (#61).
@Suite struct SwiftUIUpdateCostTests {
    private typealias Host = MacDatePickerHost

    private static let noon = Date(timeIntervalSinceReferenceDate: 818_337_600)

    private final class Box<Value> {
        var value: Value
        init(_ value: Value) { self.value = value }
    }

    private static func environment(_ extensions: MacDatePickerExtensions) -> EnvironmentValues {
        var environment = EnvironmentValues()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        environment.calendar = calendar
        environment.timeZone = .gmt
        environment.locale = Locale(identifier: "en_US")
        environment.macDatePickerLook = .graphical
        environment.macDatePickerExtensions = extensions
        return environment
    }

    @Test func aChangeThePersonMakesAsksNoDayRuleAgain() throws {
        // A control sends its action through the application object, which a test must create.
        _ = NSApplication.shared
        let asked = Box(0)
        var extensions = MacDatePickerExtensions()
        extensions.dayMark = { _ in
            asked.value += 1
            return nil
        }
        let stored = Box(Self.noon)
        let binding = Binding(get: { stored.value }, set: { stored.value = $0 })
        let host = Host(value: .date(binding), minDate: nil, maxDate: nil, elements: .yearMonthDay)
        let coordinator = host.makeCoordinator()
        let control = MacDatePickerControl(frame: .zero)
        control.now = { Self.noon }
        control.target = coordinator
        control.action = #selector(Host.Coordinator.changed(_:))
        let environment = Self.environment(extensions)

        host.update(control, coordinator: coordinator, environment: environment)
        let firstAsks = asked.value
        #expect(firstAsks > 0)

        // The person picks another day of the month: the binding is written, then SwiftUI updates.
        let month = control.graphical.monthView
        let day = try #require(month.grid.days.firstIndex { $0.isInDisplayedMonth && $0.label == "9" })
        month.press(dayAt: day)
        #expect(stored.value != Self.noon)
        #expect(coordinator.wroteBinding)
        host.update(control, coordinator: coordinator, environment: environment)

        #expect(asked.value == firstAsks)
        #expect(!coordinator.wroteBinding)

        // An update the person did not cause gives the rules again, as they may have changed.
        host.update(control, coordinator: coordinator, environment: environment)
        #expect(asked.value > firstAsks)
    }
}
