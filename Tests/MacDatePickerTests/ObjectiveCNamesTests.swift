import AppKit
import MacDatePicker
import Testing

/// The names and numbers that a nib, an archive, a binding or key-value observing stores, written
/// as literals, so a renamed class or a case added in the middle fails here
/// ([#102](https://github.com/martonpaulo/MacDatePicker/issues/102)).
@Suite struct ObjectiveCNamesTests {
    @Test func theControlHasAFixedObjectiveCNameWithNoModule() {
        #expect(NSStringFromClass(MacDatePickerControl.self) == "MacDatePickerControl")
        #expect(NSClassFromString("MacDatePickerControl") == MacDatePickerControl.self)
    }

    @Test func eachElementKeepsItsRawValue() {
        let expected: [MacDatePickerElement: Int] = [
            .day: 0, .month: 1, .year: 2, .era: 3, .hour: 4, .minute: 5, .second: 6, .dayPeriod: 7, .weekday: 8,
        ]

        #expect(MacDatePickerElement.allCases.count == expected.count)
        #expect(MacDatePickerElement.allCases.allSatisfy { expected[$0] == $0.rawValue })
    }

    @Test func eachMarkSizeKeepsItsRawValue() {
        // A switch, so a new size does not build until it is listed here.
        func expected(_ size: MacDatePickerMark.Size) -> Int {
            switch size {
            case .small: 0
            case .medium: 1
            case .large: 2
            }
        }
        let sizes: [MacDatePickerMark.Size] = [.small, .medium, .large]

        #expect(sizes.allSatisfy { expected($0) == $0.rawValue })
        #expect(MacDatePickerMark.Size(rawValue: 3) == nil)
    }
}
