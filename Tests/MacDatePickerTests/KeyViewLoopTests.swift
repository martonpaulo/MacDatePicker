import AppKit
import Testing

@testable import MacDatePicker

/// Tab and Shift-Tab move through a picker and out of it in both directions, as they do through
/// a native `NSDatePicker`, in a window that works out its key view loop itself
/// ([#170](https://github.com/martonpaulo/MacDatePicker/issues/170)).
@MainActor @Suite struct KeyViewLoopTests {
    /// The control as Full Keyboard Access makes it: an `NSControl` that takes the focus becomes
    /// a key view of its own, before its parts. A test cannot turn the system setting on, so this
    /// control stands for it.
    private final class FullKeyboardAccessControl: MacDatePickerControl {
        override var canBecomeKeyView: Bool { acceptsFirstResponder && !isHiddenOrHasHiddenAncestor }
    }

    /// A text field, a picker and a second text field, top to bottom, in a window that is never
    /// shown.
    private struct Form {
        let window: NSWindow
        let before = NSTextField(string: "before")
        let after = NSTextField(string: "after")
        let picker: MacDatePickerControl

        init(style: NSDatePicker.Style, fullKeyboardAccess: Bool) {
            picker = fullKeyboardAccess ? FullKeyboardAccessControl(frame: .zero) : MacDatePickerControl(frame: .zero)
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .gmt
            picker.calendar = calendar
            picker.locale = Locale(identifier: "en_US")
            picker.datePickerElements = [.yearMonthDay, .hourMinute]
            picker.dateValue = FieldHarness.date(2026, 12, 17)
            picker.datePickerStyle = style
            picker.sizeToFit()
            let height = picker.frame.height + 120
            window = NSWindow(
                contentRect: CGRect(x: 0, y: 0, width: 400, height: height), styleMask: [.titled],
                backing: .buffered, defer: true)
            window.isReleasedWhenClosed = false
            window.autorecalculatesKeyViewLoop = true
            before.frame = CGRect(x: 20, y: height - 40, width: 200, height: 22)
            picker.frame.origin = CGPoint(x: 20, y: 60)
            after.frame = CGRect(x: 20, y: 20, width: 200, height: 22)
            for view in [before, picker, after] { window.contentView?.addSubview(view) }
            // AppKit works the loop out when the window is ordered in, which a test never does.
            window.recalculateKeyViewLoop()
        }

        /// The view that has the focus: a text field for its field editor.
        var focused: NSView? {
            let responder = window.firstResponder
            if let editor = responder as? NSText, let field = editor.delegate as? NSView { return field }
            return responder as? NSView
        }

        /// The views Tab or Shift-Tab gives the focus to, from `start` until `end` has it or 20
        /// steps are taken. A window that is not key takes no `selectNextKeyView(_:)`, so each
        /// step selects the key view after or before the focused view, as that method does.
        func walk(from start: NSView, to end: NSView, forward: Bool) -> [NSView?] {
            window.makeFirstResponder(start)
            var path: [NSView?] = [focused]
            for _ in 0..<20 where focused !== end {
                guard let current = focused else { break }
                if forward {
                    window.selectKeyView(following: current)
                } else {
                    window.selectKeyView(preceding: current)
                }
                path.append(focused)
            }
            return path
        }
    }

    private static func names(_ path: [NSView?]) -> [String] {
        path.map { view in view.map { String(describing: type(of: $0)) } ?? "nil" }
    }

    @Test(arguments: [NSDatePicker.Style.textField, .textFieldAndStepper, .clockAndCalendar], [false, true])
    func tabAndShiftTabLeaveThePickerBothWays(style: NSDatePicker.Style, fullKeyboardAccess: Bool) {
        let form = Form(style: style, fullKeyboardAccess: fullKeyboardAccess)
        let parts: [NSView] =
            style == .clockAndCalendar
            ? [form.picker.graphical.monthView, form.picker.graphical.clockView] : [form.picker.field]

        let forward = form.walk(from: form.before, to: form.after, forward: true)
        #expect(forward.compactMap { $0 } == [form.before] + parts + [form.after], "\(Self.names(forward))")

        let backward = form.walk(from: form.after, to: form.before, forward: false)
        let back = [form.after] + parts.reversed() + [form.before]
        #expect(backward.compactMap { $0 } == back, "\(Self.names(backward))")
    }
}
