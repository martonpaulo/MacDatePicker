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

    /// The popover on a screen: a person's click, through `NSApplication.sendEvent`, reaches the
    /// overlay's event monitor and closes the popover.
    @Test(.enabled(if: NSScreen.main != nil)) func aClickOutsideAShownPopoverClosesIt() throws {
        // A popover is shown only by an app that finished launching and may own windows.
        NSApp.setActivationPolicy(.accessory)
        NSApp.finishLaunching()
        let (harness, window, spy) = Self.compact()
        window.setFrameOrigin(NSScreen.main?.visibleFrame.origin ?? .zero)
        window.orderFrontRegardless()
        defer { window.orderOut(nil) }
        try #require(window.isVisible)
        harness.press(.right)
        // timing-independent: a poll with a deadline; the popover is shown by the run loop.
        let deadline = Date.now.addingTimeInterval(5)
        while !harness.control.overlay.isShown, Date.now < deadline {
            RunLoop.current.run(mode: .default, before: .now.addingTimeInterval(0.05))
        }
        #expect(harness.control.overlay.isShown)

        NSApp.sendEvent(try Self.press(at: Self.outside(spy), in: window))
        #expect(!harness.control.overlay.isShown && harness.control.overlay.monthView == nil)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17))
    }

    private static func press(at point: CGPoint, in window: NSWindow) throws -> NSEvent {
        try #require(
            NSEvent.mouseEvent(
                with: .leftMouseDown, location: point, modifierFlags: [], timestamp: 0,
                windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1))
    }
}
