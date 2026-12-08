import MacDatePickerKit
import Testing

@testable import MacDatePicker

// The scaffold's one test: the control target builds on a Mac and reaches the rules target.
@Test func controlTargetLinksTheRules() {
    #expect(String(reflecting: MacDatePickerKit.self) == "MacDatePickerKit.MacDatePickerKit")
}
