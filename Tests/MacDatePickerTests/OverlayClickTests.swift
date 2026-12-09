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
    /// screen, so no person sees it. Whether the popover itself is shown is read by the next test,
    /// where a popover shows (#84).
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

    /// The popover itself is shown, and a person's click closes it (#84). The field's window is
    /// ordered in where no person sees it; the popover is the month's own window, which the test
    /// makes transparent, as AppKit may place it on a screen.
    @Test(.enabled("a popover under an invisibly ordered window is shown") { await Self.showsThePopover() })
    func aPersonsClickOutsideClosesThePopoverThatIsShown() throws {
        let (harness, window, spy) = Self.compact()
        defer { window.orderOut(nil) }
        let popover = try #require(Self.shownPopover(of: harness, in: window))
        #expect(popover !== window && popover.isVisible && harness.control.overlay.isShown)
        #expect(NSScreen.screens.allSatisfy { !$0.frame.intersects(popover.frame) }, "frame \(popover.frame)")

        let day = try #require(harness.field.rect(of: .day))
        NSApp.sendEvent(
            try Self.press(at: harness.field.convert(CGPoint(x: day.midX, y: day.midY), to: nil), in: window))
        #expect(harness.control.overlay.isShown && harness.control.overlay.monthView?.window === popover)

        NSApp.sendEvent(try Self.press(at: Self.outside(spy), in: window))
        Self.wait { !popover.isVisible }
        #expect(!harness.control.overlay.isShown && !popover.isVisible)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17) && harness.receiver.actions == 0)
    }

    /// Whether the overlay's popover becomes a visible window under a field whose window is
    /// ordered in invisibly. Where it does not, as with no screen, no test can show it.
    static func showsThePopover() -> Bool {
        guard NSScreen.main != nil else { return false }
        let (harness, window, _) = compact()
        defer {
            harness.control.overlay.close()
            window.orderOut(nil)
        }
        return shownPopover(of: harness, in: window) != nil
    }

    /// Orders the field's window in where no person sees it and presents the overlay again, now
    /// with its popover: the window of the month, or `nil` when no popover is shown.
    private static func shownPopover(of harness: Harness, in window: NSWindow) -> NSWindow? {
        _ = NSApplication.shared
        Offscreen.orderInvisibly(window)
        // The overlay had its month and no popover while the window was out: another date
        // segment presents it again.
        harness.press(.right)
        wait { harness.control.overlay.monthView?.window?.isVisible == true }
        guard let popover = harness.control.overlay.monthView?.window, popover.isVisible else { return nil }
        popover.alphaValue = 0
        return popover
    }

    /// Runs the run loop until a condition holds, for at most two seconds.
    private static func wait(until condition: () -> Bool) {
        // timing-independent: a poll with a deadline; a popover opens and closes in the run loop.
        let deadline = Date.now.addingTimeInterval(2)
        while !condition(), Date.now < deadline {
            RunLoop.current.run(mode: .default, before: .now.addingTimeInterval(0.05))
        }
    }

    private static func press(at point: CGPoint, in window: NSWindow) throws -> NSEvent {
        try #require(
            NSEvent.mouseEvent(
                with: .leftMouseDown, location: point, modifierFlags: [], timestamp: 0,
                windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1))
    }
}
