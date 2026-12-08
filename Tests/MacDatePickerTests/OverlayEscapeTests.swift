import AppKit
import Testing

@testable import MacDatePicker

/// Escape in a field that shows the calendar overlay: it closes the overlay, keeps the value and
/// leaves the keys with the field. Without an overlay the key is not the field's, as natively.
@Suite struct OverlayEscapeTests {
    private typealias Harness = FieldHarness

    /// A field of a date with the calendar overlay, focused in a window, before a spy.
    private static func compact() -> (Harness, NSWindow, KeySpy) {
        let harness = Harness(.yearMonthDay)
        harness.control.datePickerStyle = .textField
        harness.control.presentsCalendarOverlay = true
        let (window, spy) = Keys.inWindow(harness)
        return (harness, window, spy)
    }

    @Test func escapeInTheFieldClosesTheOverlayAndKeepsTheValueAndTheFocus() throws {
        let (harness, window, spy) = Self.compact()
        #expect(harness.control.overlay.monthView != nil)

        harness.field.keyDown(with: try Keys.down(Keys.escapeKey))

        #expect(harness.control.overlay.monthView == nil)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17) && harness.receiver.actions == 0)
        #expect(window.firstResponder === harness.field && spy.keys == 0)

        // It stays closed while the person steps the same segment, and opens for another one.
        harness.press(.up)
        #expect(harness.control.overlay.monthView == nil && harness.receiver.actions == 1)
        harness.press(.right)
        #expect(harness.control.overlay.monthView != nil)
    }

    @Test func escapeInTheMonthOfTheOverlayClosesItAndReturnsToTheField() throws {
        let (harness, window, _) = Self.compact()
        let month = try #require(harness.control.overlay.monthView)

        month.cancelOperation(nil)

        #expect(harness.control.overlay.monthView == nil)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17) && harness.receiver.actions == 0)
        #expect(window.firstResponder === harness.field)
    }

    /// Without an overlay Escape is not the field's, as natively, so it still closes a sheet.
    @Test func escapeWithoutAnOverlayGoesToTheNextResponder() throws {
        let harness = Harness(.yearMonthDay)
        let (_, spy) = Keys.inWindow(harness)

        harness.field.keyDown(with: try Keys.down(Keys.escapeKey))
        #expect(spy.keys == 1)

        // A second Escape, after the first closed the overlay, goes on too.
        let (compact, _, compactSpy) = Self.compact()
        compact.field.keyDown(with: try Keys.down(Keys.escapeKey))
        compact.field.keyDown(with: try Keys.down(Keys.escapeKey))
        #expect(compactSpy.keys == 1)
    }
}
