import AppKit
import Testing

@testable import MacDatePicker

/// A closed calendar overlay leaves no window on screen, however often it opens (#43). The
/// overlay is a popover, so the windows are counted in the window server's on-screen list, from a
/// window that is shown in an active app, as a person uses it.
///
/// It runs only where the window server lists the windows of the test process. GitHub's macOS
/// runner does not: there a shown window and an open popover are visible to AppKit, but the
/// on-screen list holds neither, and no window becomes key, so nothing can be measured there.
@Suite(.serialized) struct OverlayWindowTests {
    private static let openings = 5

    /// Whether a window this process orders front reaches the window server's on-screen list.
    static func showsWindowsOnScreen() -> Bool {
        guard NSScreen.main != nil else { return false }
        prepareApp()
        let window = Offscreen.window(holding: NSView(frame: CGRect(x: 0, y: 0, width: 40, height: 40)))
        window.orderFrontRegardless()
        defer { window.orderOut(nil) }
        wait { onScreen().contains(window.windowNumber) }
        return onScreen().contains(window.windowNumber)
    }

    /// A popover is shown only by an app that finished launching and may own windows.
    private static func prepareApp() {
        NSApp.setActivationPolicy(.accessory)
        NSApp.finishLaunching()
    }

    /// The numbers of this process's windows in the window server's on-screen list.
    private static func onScreen() -> [Int] {
        let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
        return list.filter { ($0[kCGWindowOwnerPID as String] as? Int32) == getpid() }
            .compactMap { $0[kCGWindowNumber as String] as? Int }
    }

    /// A shown window in the active app, key, that holds a view to show a popover under.
    private static func shownWindow() throws -> (NSWindow, NSView) {
        prepareApp()
        let anchor = NSView(frame: CGRect(x: 20, y: 20, width: 160, height: 24))
        let window = Offscreen.window(holding: anchor)
        window.setFrameOrigin(NSScreen.main?.visibleFrame.origin ?? .zero)
        // As in an app a person uses: the popover opens and closes with its animation.
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        try #require(window.isVisible)
        return (window, anchor)
    }

    /// The windows of this process that are visible, apart from the shown window: as AppKit
    /// counts them, and as the window server lists them on screen.
    private static func others(than window: NSWindow) -> (app: Int, screen: Int) {
        let app = NSApp.windows.filter { $0.isVisible && $0 !== window }.count
        return (app, onScreen().filter { $0 != window.windowNumber }.count)
    }

    /// Runs the run loop until a condition holds, for at most two seconds.
    private static func wait(until condition: () -> Bool) {
        // timing-independent: a poll with a deadline; the popover opens and closes in the run loop.
        let deadline = Date.now.addingTimeInterval(2)
        while !condition(), Date.now < deadline {
            RunLoop.current.run(mode: .default, before: .now.addingTimeInterval(0.05))
        }
    }

    /// Opens and closes a popover several times, and counts the openings the window server saw
    /// and the windows left after the last close.
    private static func leftovers(
        in window: NSWindow, open: () -> Void, close: () -> Void
    ) -> (opened: Int, left: (app: Int, screen: Int)) {
        let before = others(than: window)
        var opened = 0
        for _ in 0..<openings {
            open()
            wait { others(than: window).screen > before.screen }
            if others(than: window).screen > before.screen { opened += 1 }
            close()
            wait { others(than: window).screen <= before.screen }
        }
        let after = others(than: window)
        return (opened, (after.app - before.app, after.screen - before.screen))
    }

    @Test(.enabled("the window server lists this process's windows") { await Self.showsWindowsOnScreen() })
    func aClosedOverlayLeavesNoWindow() throws {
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

        // The control case that names the cause: a plain popover, made again for each opening and
        // released at its close, as the overlay does. When it leaves windows too, they are the
        // system's.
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
