import AppKit
import Testing

@testable import MacDatePicker

/// Escape in a field that shows the calendar overlay: it closes the overlay, keeps the value and
/// leaves the keys with the field. Without an overlay the key is not the field's, as natively.
/// Each key goes through `NSWindow.sendEvent`, as AppKit delivers a person's key (#51).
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

        window.sendEvent(try Keys.down(Keys.escapeKey))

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
        // The overlay's month in a window of its own, with the keys, as in the overlay's panel.
        let overlayWindow = Offscreen.window(holding: month)
        #expect(overlayWindow.makeFirstResponder(month))

        overlayWindow.sendEvent(try Keys.down(Keys.escapeKey))

        #expect(harness.control.overlay.monthView == nil)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17) && harness.receiver.actions == 0)
        #expect(window.firstResponder === harness.field)
    }

    /// Without an overlay Escape is not the field's, as natively, so it still closes a sheet.
    @Test func escapeWithoutAnOverlayGoesToTheNextResponder() throws {
        let harness = Harness(.yearMonthDay)
        let (window, spy) = Keys.inWindow(harness)

        window.sendEvent(try Keys.down(Keys.escapeKey))
        #expect(spy.keys == 1)

        // A second Escape, after the first closed the overlay, goes on too.
        let (compact, compactWindow, compactSpy) = Self.compact()
        #expect(compact.control.overlay.monthView != nil)
        compactWindow.sendEvent(try Keys.down(Keys.escapeKey))
        compactWindow.sendEvent(try Keys.down(Keys.escapeKey))
        #expect(compactSpy.keys == 1)
    }

    /// The native overlay closes when the app is no longer active (#51).
    @Test func theOverlayClosesWhenTheAppResignsActiveAndKeepsTheValue() {
        let (harness, window, _) = Self.compact()
        #expect(harness.control.overlay.monthView != nil)

        NotificationCenter.default.post(name: NSApplication.didResignActiveNotification, object: NSApp)

        #expect(harness.control.overlay.monthView == nil)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17) && harness.receiver.actions == 0)
        #expect(window.firstResponder === harness.field)
        // Another segment shows it again.
        harness.press(.right)
        #expect(harness.control.overlay.monthView != nil)
    }

    /// The first click on a day of the overlay picks it, though the overlay's window is not the
    /// key window yet; the month of the graphical style keeps AppKit's default (#51).
    @Test func theFirstClickOnTheOverlayPicksADay() throws {
        let (harness, _, _) = Self.compact()
        let month = try #require(harness.control.overlay.monthView)

        #expect(month.acceptsFirstMouse(for: nil))
        #expect(!harness.control.graphical.monthView.acceptsFirstMouse(for: nil))
    }
}
