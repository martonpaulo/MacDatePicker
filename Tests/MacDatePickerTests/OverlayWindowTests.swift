import AppKit
import Testing

@testable import MacDatePicker

/// A closed calendar overlay leaves no window on screen, however often it opens (#43). The
/// overlay is a popover, so the windows are counted on a screen, in a window that is shown.
@Suite(.serialized) struct OverlayWindowTests {
    private static let openings = 5

    /// A shown window that holds a view to show a popover under.
    private static func shownWindow() throws -> (NSWindow, NSView) {
        // A popover is shown only by an app that finished launching and may own windows.
        NSApp.setActivationPolicy(.accessory)
        NSApp.finishLaunching()
        let anchor = NSView(frame: CGRect(x: 20, y: 20, width: 160, height: 24))
        let window = Offscreen.window(holding: anchor)
        window.setFrameOrigin(NSScreen.main?.visibleFrame.origin ?? .zero)
        window.orderFrontRegardless()
        // As in an app a person uses: the app is active and the window is key, so the popover
        // opens and closes with its animation.
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        try #require(window.isVisible)
        return (window, anchor)
    }

    /// The windows of this process that are visible, apart from the shown window: as AppKit
    /// counts them, and as the window server lists them on screen.
    private static func others(than window: NSWindow) -> (app: Int, screen: Int) {
        let app = NSApp.windows.filter { $0.isVisible && $0 !== window }.count
        let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
        let screen = list.filter {
            ($0[kCGWindowOwnerPID as String] as? Int32) == getpid()
                && ($0[kCGWindowNumber as String] as? Int) != window.windowNumber
        }.count
        return (app, screen)
    }

    /// Runs the run loop until a condition holds, for at most two seconds.
    private static func wait(until condition: () -> Bool) {
        // timing-independent: a poll with a deadline; the popover opens and closes in the run loop.
        let deadline = Date.now.addingTimeInterval(2)
        while !condition(), Date.now < deadline {
            RunLoop.current.run(mode: .default, before: .now.addingTimeInterval(0.05))
        }
    }

    /// Opens and closes a popover several times, and counts the windows left after each close.
    private static func leftovers(
        in window: NSWindow, open: () -> Void, close: () -> Void
    ) -> (opened: Int, left: (app: Int, screen: Int)) {
        let before = others(than: window)
        var opened = 0
        var trace: [String] = []
        for _ in 0..<openings {
            open()
            wait { others(than: window).app > before.app }
            let shown = others(than: window)
            if shown.app > before.app { opened += 1 }
            close()
            let closing = others(than: window)
            wait { others(than: window).app <= before.app }
            trace.append("shown \(shown), right after close \(closing), later \(others(than: window))")
        }
        wait { others(than: window).screen <= before.screen }
        let after = others(than: window)
        // A trace for the run's log, read while the cause of #43 is measured.
        FileHandle.standardError.write(
            Data("OverlayWindowTests: before \(before), key \(window.isKeyWindow), \(trace), after \(after)\n".utf8))
        return (opened, (after.app - before.app, after.screen - before.screen))
    }

    @Test(.enabled(if: NSScreen.main != nil)) func aClosedOverlayLeavesNoWindow() throws {
        let (window, anchor) = try Self.shownWindow()
        defer { window.orderOut(nil) }
        let overlay = CalendarOverlay()
        let day = FieldHarness.date(2026, 12, 17)
        let ours = Self.leftovers(
            in: window,
            open: {
                overlay.present(
                    date: day, isEmpty: false, allowed: nil, today: day, calendar: .current, locale: .current,
                    under: anchor)
            }, close: overlay.close)

        // The control case: a plain popover, made again for each opening, as the overlay does.
        var plain: NSPopover?
        let system = Self.leftovers(
            in: window,
            open: {
                let popover = NSPopover()
                let controller = NSViewController()
                controller.view = NSView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
                popover.contentViewController = controller
                popover.behavior = .applicationDefined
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
        #expect(ours.left.app == 0 && ours.left.screen == 0, "\(report)")
    }
}
