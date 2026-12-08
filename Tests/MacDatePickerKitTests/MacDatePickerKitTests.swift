import Testing

@testable import MacDatePickerKit

// The scaffold's one test: the rules target builds and links without AppKit or SwiftUI.
@Test func rulesTargetLinks() {
    #expect(String(reflecting: MacDatePickerKit.self) == "MacDatePickerKit.MacDatePickerKit")
}
