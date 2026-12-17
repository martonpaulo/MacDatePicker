import AppKit
import Testing

@testable import MacDatePicker

/// While the calendar overlay is shown, the field's window keeps the keyboard: the overlay is a
/// child panel that never becomes the key window, as the native overlay's panel (#51). The
/// overlay's seam stands in for a window on a screen, so the panel is made and attached without
/// a test window shown to a person: the field's window stands beyond every screen.
@Suite struct OverlayKeyWindowTests {
    private typealias Harness = FieldHarness

    /// A field of a date, focused in its window, with the overlay's panel shown under it.
    private static func shown() throws -> (Harness, NSWindow, NSWindow) {
        let harness = Harness(.yearMonthDay)
        harness.control.datePickerStyle = .textField
        harness.control.overlay.isOnScreen = { _ in true }
        harness.control.presentsCalendarOverlay = true
        let window = Offscreen.window(holding: harness.control)
        let screens = NSScreen.screens.reduce(CGRect.zero) { $0.union($1.frame) }
        window.setFrameOrigin(CGPoint(x: screens.maxX + 10_000, y: screens.maxY + 10_000))
        #expect(window.makeFirstResponder(harness.control))
        let month = try #require(harness.control.overlay.monthView)
        let panel = try #require(month.window)
        return (harness, window, panel)
    }

    @Test func theOverlayIsAChildPanelOfTheFieldsWindowThatNeverBecomesKey() throws {
        let (harness, window, panel) = try Self.shown()

        #expect(panel !== window && panel === harness.control.overlay.panel)
        #expect(panel.parent === window && window.childWindows?.contains(panel) == true)
        #expect(!panel.canBecomeKey && !panel.canBecomeMain)
        // Asked to, the panel still does not take the keys; the field keeps them in its window.
        panel.makeKey()
        #expect(!panel.isKeyWindow && NSApp.keyWindow !== panel)
        #expect(window.canBecomeKey && window.firstResponder === harness.field)

        // The panel stands under the field, its leading edge on the field's.
        let field = window.convertToScreen(harness.field.convert(harness.field.bounds, to: nil))
        #expect(panel.frame.maxY < field.minY && abs(panel.frame.minX - field.minX) < 1)

        // Escape through the field's window closes it.
        window.sendEvent(try Keys.down(Keys.escapeKey))
        #expect(harness.control.overlay.panel == nil && panel.parent == nil && !panel.isVisible)
    }

    @Test func aDigitTypedWithTheOverlayOpenChangesTheFieldsSelectedSegment() throws {
        let (harness, window, panel) = try Self.shown()
        harness.field.select(.day)

        window.sendEvent(try Keys.down((characters: "5", code: 23)))

        #expect(harness.field.selectedPart == .day && harness.text(of: .day) == "05")
        #expect(harness.control.dateValue == Harness.date(2026, 12, 5) && harness.receiver.actions == 1)
        // The overlay stays open and shows the new day.
        #expect(harness.control.overlay.panel === panel)
        #expect(harness.control.overlay.monthView?.model.selection?.lowerBound == Harness.date(2026, 12, 5))
    }

    /// A click on a day picks it and leaves the keys with the field: the next digit and Escape,
    /// sent through the field's window, reach the field.
    @Test func afterAClickOnADayTheKeysStillReachTheField() throws {
        let (harness, window, panel) = try Self.shown()
        let month = try #require(harness.control.overlay.monthView)
        let tenth = month.dayRect(
            at: try #require(month.grid.days.firstIndex { $0.isInDisplayedMonth && $0.label == "10" }))

        // The month picks a day on the press of the click.
        month.mouseDown(with: try Keys.mouse(.leftMouseDown, at: CGPoint(x: tenth.midX, y: tenth.midY), in: month))

        #expect(harness.control.dateValue == Harness.date(2026, 12, 10) && harness.receiver.actions == 1)
        #expect(!panel.isKeyWindow && window.firstResponder === harness.field)
        harness.field.select(.month)
        window.sendEvent(try Keys.down((characters: "3", code: 20)))
        #expect(harness.control.dateValue == Harness.date(2026, 3, 10) && harness.receiver.actions == 2)
        window.sendEvent(try Keys.down(Keys.escapeKey))
        #expect(harness.control.overlay.monthView == nil && panel.parent == nil)
        #expect(window.firstResponder === harness.field)
    }
}
