import AppKit
import MacDatePicker
import Testing

// A nib, a subclass and a delegate with no method, as for `NSDatePicker` (#98). This file imports
// the module without `@testable`, as an app does, so the subclass and the delegate below build
// only against the public API.

/// A subclass an app could declare: it adds a property and overrides a method of the control.
private final class EventDatePicker: MacDatePickerControl {
    private(set) var layouts = 0

    override func layout() {
        super.layout()
        layouts += 1
    }
}

/// A delegate that implements nothing, as a native `NSDatePickerCellDelegate` may.
private final class SilentDelegate: MacDatePickerDelegate {}

@Suite struct NibAndSubclassTests {
    private static let date = Date(timeIntervalSinceReferenceDate: 820_000_000)

    @Test func anArchivedControlLoadsWorkingWithTheDefaultValues() throws {
        let original = MacDatePickerControl(frame: NSRect(x: 4, y: 8, width: 180, height: 24))
        let parts = original.subviews.count
        let data = try NSKeyedArchiver.archivedData(withRootObject: original, requiringSecureCoding: false)
        let unarchiver = try NSKeyedUnarchiver(forReadingFrom: data)
        unarchiver.requiresSecureCoding = false
        let loaded = try #require(
            unarchiver.decodeObject(forKey: NSKeyedArchiveRootObjectKey) as? MacDatePickerControl)
        // A control made in code has the native defaults (`MacDatePickerControlTests`).
        let fresh = MacDatePickerControl(frame: .zero)

        #expect(original.subviews.count == parts)
        #expect(loaded.subviews.count == parts)
        #expect(loaded.frame == original.frame)
        #expect(loaded.datePickerStyle == fresh.datePickerStyle && loaded.datePickerMode == fresh.datePickerMode)
        #expect(loaded.datePickerElements == fresh.datePickerElements)
        #expect(loaded.isBezeled && !loaded.isBordered && !loaded.drawsBackground)
        #expect(loaded.minDate == nil && loaded.maxDate == nil)
        #expect(loaded.intrinsicContentSize == original.intrinsicContentSize)

        loaded.dateValue = Self.date
        #expect(loaded.dateValue == Self.date)
    }

    @Test func aSubclassBuildsAndKeepsTheControlsBehaviour() {
        let picker = EventDatePicker(frame: .zero)
        picker.datePickerStyle = .clockAndCalendar
        picker.dateValue = Self.date
        picker.sizeToFit()
        picker.layoutSubtreeIfNeeded()

        #expect(picker.dateValue == Self.date)
        #expect(picker.layouts > 0)
    }

    @Test func aDelegateWithNoMethodKeepsTheValue() {
        let picker = MacDatePickerControl(frame: .zero)
        let delegate = SilentDelegate()
        picker.delegate = delegate

        picker.dateValue = Self.date

        #expect(picker.dateValue == Self.date)
        #expect(picker.delegate === delegate)
    }
}
