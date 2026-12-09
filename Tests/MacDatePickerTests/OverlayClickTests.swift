import AppKit
import Testing

@testable import MacDatePicker

/// A click outside the calendar overlay closes it, as a popover closes on a click outside its
/// bounds, and a click on the control keeps it open (#84).
@Suite(.serialized) struct OverlayClickTests {
    private typealias Harness = FieldHarness

    /// A field of a date with the calendar overlay, focused in a window, before a spy.
    private static func compact() -> (Harness, NSWindow, KeySpy) {
        let harness = Harness(.yearMonthDay)
        harness.control.datePickerStyle = .textField
        harness.control.presentsCalendarOverlay = true
        let (window, spy) = Keys.inWindow(harness)
        return (harness, window, spy)
    }

    /// A point of the window outside the control.
    private static func outside(_ spy: KeySpy) -> CGPoint {
        spy.convert(CGPoint(x: spy.bounds.maxX - 1, y: spy.bounds.maxY - 1), to: nil)
    }

    @Test func aClickInTheFieldsWindowOutsideTheControlClosesTheOverlayAndKeepsTheValue() {
        let (harness, window, spy) = Self.compact()
        #expect(harness.control.overlay.monthView != nil)

        harness.control.overlay.mouseDown(in: window, at: Self.outside(spy))

        #expect(harness.control.overlay.monthView == nil)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17) && harness.receiver.actions == 0)
        // It stays closed while the same segment is stepped, and a selected segment opens it.
        harness.press(.up)
        #expect(harness.control.overlay.monthView == nil && harness.receiver.actions == 1)
        harness.press(.right)
        #expect(harness.control.overlay.monthView != nil)
    }

    @Test func aClickInAnotherWindowOfTheAppClosesTheOverlay() {
        let (harness, _, _) = Self.compact()
        let other = Offscreen.window(holding: NSView(frame: CGRect(x: 0, y: 0, width: 50, height: 50)))

        harness.control.overlay.mouseDown(in: other, at: CGPoint(x: 10, y: 10))

        #expect(harness.control.overlay.monthView == nil)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17))
    }

    @Test func aClickOnTheControlOrInTheOverlayKeepsItOpen() throws {
        let (harness, window, _) = Self.compact()
        let field = harness.field
        let month = try #require(harness.control.overlay.monthView)
        let overlayWindow = Offscreen.window(holding: month)

        harness.control.overlay.mouseDown(in: window, at: field.convert(CGPoint(x: 2, y: 2), to: nil))
        harness.control.overlay.mouseDown(in: overlayWindow, at: CGPoint(x: 10, y: 10))
        harness.control.overlay.mouseDown(in: nil, at: .zero)

        #expect(harness.control.overlay.monthView === month)
    }

    /// A person's click goes through `NSApplication.sendEvent`, which hands it to the overlay's
    /// event monitor before the window: a click outside closes the overlay, one on the field
    /// keeps it. The window is ordered in, so the click names it, yet transparent and off every
    /// screen, so no person sees it. Whether the popover itself is shown is not read: on the CI
    /// runner `NSPopover` does not show (#84).
    @Test(.enabled(if: NSScreen.main != nil)) func aPersonsClickReachesTheOverlaysMonitor() throws {
        let (harness, window, spy) = Self.compact()
        Offscreen.orderInvisibly(window)
        defer { window.orderOut(nil) }
        try #require(window.isVisible && Offscreen.isInvisible(window))
        let month = try #require(harness.control.overlay.monthView)

        let day = try #require(harness.field.rect(of: .day))
        NSApp.sendEvent(
            try Self.press(at: harness.field.convert(CGPoint(x: day.midX, y: day.midY), to: nil), in: window))
        #expect(harness.control.overlay.monthView === month)

        NSApp.sendEvent(try Self.press(at: Self.outside(spy), in: window))
        #expect(harness.control.overlay.monthView == nil)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17) && harness.receiver.actions == 0)
    }

    private static func press(at point: CGPoint, in window: NSWindow) throws -> NSEvent {
        try #require(
            NSEvent.mouseEvent(
                with: .leftMouseDown, location: point, modifierFlags: [], timestamp: 0,
                windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1))
    }
}
