import AppKit
import SwiftUI
import Testing

@testable import MacDatePicker

/// Undo and Redo of each change the person makes, on the undo manager of the control's window
/// (#85). The instant is 17 December 2026, 15:30:20 UTC.
@Suite struct UndoTests {
    private typealias Harness = FieldHarness

    /// An undo manager that puts each step it is given in a group of its own, as the run loop
    /// does for each event, and counts the steps.
    private final class StepCounter: UndoManager {
        var steps = 0

        override func registerUndo(withTarget target: Any, selector: Selector, object anObject: Any?) {
            guard groupingLevel == 0 else {
                return super.registerUndo(withTarget: target, selector: selector, object: anObject)
            }
            steps += 1
            beginUndoGrouping()
            super.registerUndo(withTarget: target, selector: selector, object: anObject)
            endUndoGrouping()
        }
    }

    /// Gives a window the test's undo manager, as an app's window delegate does.
    private final class Desk: NSObject, NSWindowDelegate {
        let harness: Harness
        let undo = StepCounter()
        let window: NSWindow

        var control: MacDatePickerControl { harness.control }

        init(_ elements: NSDatePicker.ElementFlags = .yearMonthDay, style: NSDatePicker.Style = .textFieldAndStepper) {
            harness = Harness(elements)
            harness.control.datePickerStyle = style
            harness.control.allowsUndo = true
            harness.control.sizeToFit()
            window = Offscreen.window(holding: harness.control)
            undo.groupsByEvent = false
            super.init()
            window.delegate = self
            window.makeFirstResponder(harness.control)
            harness.control.layoutSubtreeIfNeeded()
            harness.reset()
        }

        func windowWillReturnUndoManager(_ window: NSWindow) -> UndoManager? { undo }
    }

    private static let start = Harness.date(2026, 12, 17)

    // MARK: Each kind of change

    @Test func aStepIsUndoneAndRedoneWithTheActionAndTheObservers() {
        let desk = Desk()
        let control = desk.control
        let record = Record()
        let observation = control.observe(\.dateValue) { _, _ in record.count += 1 }
        defer { observation.invalidate() }
        desk.harness.field.select(.day)

        desk.harness.press(.up)
        #expect(control.dateValue == Harness.date(2026, 12, 18) && desk.undo.canUndo && desk.undo.steps == 1)
        #expect(control.undoManager === desk.undo)

        desk.undo.undo()
        #expect(control.dateValue == Self.start && desk.harness.text(of: .day) == "17")
        #expect(desk.harness.receiver.actions == 2 && record.count == 2 && desk.undo.canRedo)

        desk.undo.redo()
        #expect(control.dateValue == Harness.date(2026, 12, 18) && desk.harness.receiver.actions == 3)
        #expect(record.count == 3 && desk.undo.canUndo)
    }

    @Test func aCommittedTypedValueIsOneStep() {
        let desk = Desk()

        desk.harness.type("25", into: .day)
        #expect(desk.control.dateValue == Harness.date(2026, 12, 25) && desk.undo.steps == 1)

        desk.undo.undo()
        #expect(desk.control.dateValue == Self.start)
    }

    @Test func aHeldStepperPressIsOneStep() {
        let desk = Desk()
        desk.harness.field.select(.day)

        desk.control.stepper.press(.up)
        desk.harness.time.fire()
        desk.harness.time.fire()
        desk.control.stepper.release()
        #expect(desk.control.dateValue == Harness.date(2026, 12, 20) && desk.undo.steps == 1)

        // A second press is a step of its own.
        desk.control.stepper.press(.up)
        desk.control.stepper.release()
        #expect(desk.undo.steps == 2)
        desk.undo.undo()
        desk.undo.undo()
        #expect(desk.control.dateValue == Self.start)
    }

    @Test func pasteIsUndone() {
        let desk = Desk()
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        desk.harness.field.pasteboard = pasteboard
        pasteboard.clearContents()
        pasteboard.setString("2026-12-03", forType: .string)

        desk.harness.field.paste(nil)
        #expect(desk.control.dateValue == Harness.date(2026, 12, 3) && desk.undo.steps == 1)

        desk.undo.undo()
        #expect(desk.control.dateValue == Self.start)
    }

    @Test func cutAndForwardDeleteOfAnOptionalDateAreUndone() {
        let desk = Desk()
        desk.control.selectionKind = .optionalDate
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        desk.harness.field.pasteboard = pasteboard
        desk.harness.reset()

        desk.harness.field.cut(nil)
        #expect(desk.control.selectedDate == nil && desk.undo.steps == 1)
        desk.undo.undo()
        #expect(desk.control.selectedDate == Self.start && desk.harness.text == "12/17/2026")
        #expect(desk.harness.receiver.actions == 2)

        desk.harness.press(.forwardDelete)
        #expect(desk.control.selectedDate == nil && desk.undo.steps == 2)
        desk.undo.undo()
        #expect(desk.control.selectedDate == Self.start)
        desk.undo.redo()
        #expect(desk.control.selectedDate == nil)
    }

    @Test func aPickedDayIsUndone() throws {
        let desk = Desk(style: .clockAndCalendar)
        let month = desk.control.graphical.monthView
        let index = try #require(month.grid.days.firstIndex { $0.label == "10" && $0.isInDisplayedMonth })

        month.press(dayAt: index)
        #expect(desk.control.dateValue == Harness.date(2026, 12, 10) && desk.undo.steps == 1)

        desk.undo.undo()
        #expect(desk.control.dateValue == Self.start && month.model.selection?.lowerBound == Self.start)
    }

    @Test func aDragOfAClockHandIsOneStep() throws {
        let desk = Desk([.yearMonthDay, .hourMinuteSecond], style: .clockAndCalendar)
        let clock = desk.control.graphical.clockView
        // At 15:30 the minute hand points at six.
        let hand = clock.point(atAngle: 180, distance: 55)

        clock.mouseDown(with: try Keys.mouse(.leftMouseDown, at: hand, in: clock))
        clock.mouseDragged(
            with: try Keys.mouse(.leftMouseDragged, at: clock.point(atAngle: 90, distance: 55), in: clock))
        clock.mouseDragged(
            with: try Keys.mouse(.leftMouseDragged, at: clock.point(atAngle: 0, distance: 55), in: clock))
        clock.mouseUp(with: try Keys.mouse(.leftMouseUp, at: clock.point(atAngle: 0, distance: 55), in: clock))
        #expect(desk.control.dateValue != Self.start && desk.undo.steps == 1)

        desk.undo.undo()
        #expect(desk.control.dateValue == Self.start)
    }

    @Test func aChangedDurationIsUndone() {
        let desk = Desk()
        desk.control.selectionKind = .duration
        desk.control.duration = 90
        desk.harness.field.select(.minute)

        desk.harness.press(.up)
        #expect(desk.control.duration == 150 && desk.undo.steps == 1)

        desk.undo.undo()
        #expect(desk.control.duration == 90)
    }

    // MARK: A control that leaves its window

    @Test func aControlRemovedFromItsWindowTakesItsStepsAlong() {
        let desk = Desk()
        desk.harness.field.select(.day)
        desk.harness.press(.up)
        #expect(desk.undo.canUndo)

        desk.control.removeFromSuperview()

        #expect(!desk.undo.canUndo)
        #expect(desk.control.dateValue == Harness.date(2026, 12, 18))
    }

    @Test func undoAfterAFreedControlChangesNothing() {
        weak var freed: MacDatePickerControl?
        // The pool frees what AppKit autoreleased, so the control is gone after it.
        let (undo, window) = autoreleasepool {
            let desk = Desk()
            freed = desk.control
            desk.harness.field.select(.day)
            desk.harness.press(.up)
            desk.control.removeFromSuperview()
            desk.window.delegate = nil
            return (desk.undo, desk.window)
        }

        #expect(freed == nil && undo.steps == 1)
        undo.undo()
        #expect(!undo.canUndo && !undo.canRedo && window.contentView?.subviews.isEmpty == true)
    }

    // MARK: Changes that register nothing

    @Test func aValueSetInCodeRegistersNothing() {
        let desk = Desk()

        desk.control.dateValue = Harness.date(2026, 12, 1)
        desk.control.minDate = Harness.date(2026, 12, 5)
        desk.control.selectionKind = .optionalDate
        desk.control.selectedDate = nil

        #expect(!desk.undo.canUndo && desk.undo.steps == 0)
    }

    @Test func undoIsOffByDefault() {
        let desk = Desk()
        desk.control.allowsUndo = false
        desk.harness.field.select(.day)

        desk.harness.press(.up)

        #expect(MacDatePickerControl(frame: .zero).allowsUndo == false)
        #expect(desk.control.dateValue == Harness.date(2026, 12, 18) && !desk.undo.canUndo)
    }

    @Test func theSwiftUIModifierTurnsUndoOn() throws {
        let plain = try Offscreen.control(hosting: MacDatePicker("Date", selection: .constant(Self.start)))
        let on = try Offscreen.control(
            hosting: MacDatePicker("Date", selection: .constant(Self.start)).macDatePickerUndo())

        #expect(!plain.allowsUndo && on.allowsUndo)
    }

    /// What an observer was told. The observer's closure runs outside the main actor's checks.
    nonisolated private final class Record: @unchecked Sendable {
        var count = 0
    }
}
