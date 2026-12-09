import AppKit
import SwiftUI
import Testing

@testable import MacDatePicker

/// The field with its stepper takes the room of the native one: the same fitting size, the same
/// intrinsic content size inside the same alignment insets, in AppKit and in SwiftUI (#38).
@Suite struct StepperFieldSizeTests {
    private typealias Harness = FieldHarness

    private static let elements: NSDatePicker.ElementFlags = [.yearMonthDay, .hourMinute]
    private static let sizes: [NSControl.ControlSize] = [.mini, .small, .regular, .large, .extraLarge]

    private static func native(_ locale: String, _ size: NSControl.ControlSize) -> NSDatePicker {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let native = NSDatePicker(frame: .zero)
        native.calendar = calendar
        native.locale = Locale(identifier: locale)
        native.timeZone = .gmt
        native.datePickerStyle = .textFieldAndStepper
        native.datePickerElements = elements
        native.controlSize = size
        native.dateValue = Harness.date(2026, 12, 17)
        native.sizeToFit()
        return native
    }

    private static func describe(_ insets: NSEdgeInsets) -> String {
        "top \(insets.top), left \(insets.left), bottom \(insets.bottom), right \(insets.right)"
    }

    private static func same(_ one: NSEdgeInsets, _ other: NSEdgeInsets) -> Bool {
        one.top == other.top && one.left == other.left && one.bottom == other.bottom && one.right == other.right
    }

    @Test(arguments: 0..<5)
    func theStepperStyleHasTheNativeSizes(sizeIndex: Int) {
        let size = Self.sizes[sizeIndex]
        let harness = Harness(Self.elements)
        harness.control.datePickerStyle = .textFieldAndStepper
        harness.control.controlSize = size
        let native = Self.native("en_US", size)
        let ours = harness.control

        #expect(ours.fittingSize == native.fittingSize, "fitting at \(size.rawValue): \(native.fittingSize)")
        #expect(
            ours.intrinsicContentSize == native.intrinsicContentSize,
            "intrinsic at \(size.rawValue): \(native.intrinsicContentSize)")
        #expect(
            Self.same(ours.alignmentRectInsets, native.alignmentRectInsets),
            "insets at \(size.rawValue): \(Self.describe(native.alignmentRectInsets))")
    }

    /// A right-to-left locale puts the stepper and its inset on the left, as natively.
    @Test func aRightToLeftLocaleMovesTheInsetToTheLeft() {
        let harness = Harness(Self.elements, locale: "ar_SA")
        harness.control.datePickerStyle = .textFieldAndStepper
        let native = Self.native("ar_SA", .regular)

        #expect(
            Self.same(harness.control.alignmentRectInsets, native.alignmentRectInsets),
            "insets: \(Self.describe(native.alignmentRectInsets))")
    }

    @Test func theFieldAloneHasNoInsets() {
        let harness = Harness(Self.elements)
        harness.control.datePickerStyle = .textField

        #expect(Self.same(harness.control.alignmentRectInsets, NSEdgeInsetsZero))
        #expect(harness.control.intrinsicContentSize == harness.control.fittingSize)
    }

    /// SwiftUI lays out the stepper field in the room of the native `DatePicker`, so a label
    /// beside it has the same width left.
    @Test func swiftUIGivesTheStepperFieldTheRoomOfTheNativeOne() throws {
        let date = Harness.date(2026, 12, 17)
        let locale = Locale(identifier: "en_US")
        let native = NSHostingView(
            rootView: DatePicker("", selection: .constant(date), displayedComponents: [.date, .hourAndMinute])
                .labelsHidden().datePickerStyle(.stepperField)
                .environment(\.locale, locale).environment(\.timeZone, .gmt))
        let ours = NSHostingView(
            rootView: MacDatePicker("", selection: .constant(date), displayedComponents: [.date, .hourAndMinute])
                .labelsHidden().macDatePickerStyle(.stepperField)
                .environment(\.locale, locale).environment(\.timeZone, .gmt))

        #expect(ours.fittingSize == native.fittingSize, "native: \(native.fittingSize)")
        // The control keeps its whole fitting size as its frame, outside the room SwiftUI gives.
        let control = try Offscreen.control(
            hosting: MacDatePicker("", selection: .constant(date), displayedComponents: [.date, .hourAndMinute])
                .labelsHidden().macDatePickerStyle(.stepperField)
                .environment(\.locale, locale).environment(\.timeZone, .gmt))
        #expect(control.frame.size == control.fittingSize, "frame: \(control.frame.size)")
    }
}
