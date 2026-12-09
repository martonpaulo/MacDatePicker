import AppKit
import Testing

@testable import MacDatePicker

/// A closed calendar overlay leaves no window behind, however often it opens (#43). The overlay
/// is a popover, so each opening adds a visible window to `NSApp.windows`, and each close must
/// remove it. The window that holds the anchor is ordered in where no person sees it.
///
/// The window server's on-screen list is not read here: it lists only a window on a screen, and
/// no test shows one (#84). It was measured once on a real screen, with the same five openings:
/// the row of #43 in `docs/answered-suspicions.md`.
@Suite(.serialized) struct OverlayWindowTests {
    private static let openings = 5

    /// Whether a popover shown under a view of an invisibly ordered window becomes a visible
    /// window of the app. Where it does not, no opening can be counted.
    static func showsPopovers() -> Bool {
        guard NSScreen.main != nil else { return false }
        let (window, anchor) = orderedWindow()
        defer { window.orderOut(nil) }
        let popover = plainPopover()
        popover.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .maxY)
        defer { popover.close() }
        wait { others(than: window) > 0 }
        return others(than: window) > 0
    }

    /// A popover is shown only by an app that finished launching and may own windows.
    /// `NSApplication.shared` makes the application object: `NSApp` is nil until then.
    private static func prepareApp() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        app.finishLaunching()
    }

    /// A window ordered in where no person sees it, with a view to show a popover under.
    private static func orderedWindow() -> (NSWindow, NSView) {
        prepareApp()
        let anchor = NSView(frame: CGRect(x: 20, y: 20, width: 160, height: 24))
        let window = Offscreen.window(holding: anchor)
        Offscreen.orderInvisibly(window)
        return (window, anchor)
    }

    /// A popover with an empty view that closes only when it is told to, as the overlay's does.
    private static func plainPopover() -> NSPopover {
        let popover = NSPopover()
        let controller = NSViewController()
        controller.view = NSView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        popover.contentViewController = controller
        popover.behavior = .applicationDefined
        return popover
    }

    /// The visible windows of the app, apart from the ordered window.
    private static func others(than window: NSWindow) -> Int {
        NSApp.windows.filter { $0.isVisible && $0 !== window }.count
    }

    /// Runs the run loop until a condition holds, for at most two seconds.
    private static func wait(until condition: () -> Bool) {
        // timing-independent: a poll with a deadline; the popover opens and closes in the run loop.
        let deadline = Date.now.addingTimeInterval(2)
        while !condition(), Date.now < deadline {
            RunLoop.current.run(mode: .default, before: .now.addingTimeInterval(0.05))
        }
    }

    /// Opens and closes a popover several times, and counts the openings that added a visible
    /// window and the windows left after the last close.
    private static func leftovers(
        in window: NSWindow, open: () -> Void, close: () -> Void
    ) -> (opened: Int, left: Int) {
        let before = others(than: window)
        var opened = 0
        for _ in 0..<openings {
            open()
            wait { others(than: window) > before }
            if others(than: window) > before { opened += 1 }
            close()
            wait { others(than: window) <= before }
        }
        return (opened, others(than: window) - before)
    }

    @Test(.enabled("a popover under an invisibly ordered window is shown") { await Self.showsPopovers() })
    func aClosedOverlayLeavesNoWindow() throws {
        let (window, anchor) = Self.orderedWindow()
        defer { window.orderOut(nil) }
        try #require(window.isVisible && Offscreen.isInvisible(window))
        let overlay = CalendarOverlay()
        let day = FieldHarness.date(2026, 12, 17)
        let ours = Self.leftovers(
            in: window,
            open: {
                overlay.present(
                    date: day, isEmpty: false, allowed: nil, today: day, calendar: .current, locale: .current,
                    under: anchor)
            }, close: overlay.close)

        // The control case that names the cause: a plain popover, made again for each opening and
        // released at its close, as the overlay does. When it leaves windows too, they are the
        // system's.
        var plain: NSPopover?
        let system = Self.leftovers(
            in: window,
            open: {
                let popover = Self.plainPopover()
                popover.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .maxY)
                plain = popover
            },
            close: {
                plain?.close()
                plain = nil
            })
        let report =
            "overlay: opened \(ours.opened), left \(ours.left); "
            + "plain popover: opened \(system.opened), left \(system.left)"

        #expect(ours.opened == Self.openings, "\(report)")
        #expect(ours.left == 0, "\(report)")
    }
}
