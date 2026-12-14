import AppKit
import MacDatePickerKit

/// Undo and Redo of each change the person makes, with `allowsUndo`, as a Mac text field
/// registers its typing, Cut and Paste (#85). HIG › Undo and redo: people expect to undo every
/// action they performed.
///
/// A held stepper press and a drag of a hand or of a range are one step. The step has no name
/// of its own: the package holds no word, so the Edit menu reads the system's «Undo».
extension MacDatePickerControl {
    /// What a change the person makes can change: the selection, the values of the selection
    /// kinds, and the duration.
    struct UndoState: Equatable {
        var selection: SelectionRules.RangeSelection
        var extras: SelectionExtension
        var seconds: TimeInterval
    }

    /// One press or drag that changes the value more than once while it is held.
    enum UndoGesture: Equatable {
        case stepper(Int)
        case clockHand(Int)
        case monthDrag(Int)
    }

    /// The undo manager's object for one step.
    final class UndoStep: NSObject {
        let state: UndoState

        init(_ state: UndoState) {
            self.state = state
        }
    }

    /// The press or drag in progress, if any.
    private var heldGesture: UndoGesture? {
        if stepper.pressed != nil { return .stepper(stepper.pressCount) }
        guard let graphical = madeGraphical else { return nil }
        if graphical.clockView.isDraggingHand { return .clockHand(graphical.clockView.dragCount) }
        if graphical.monthView.isDraggingRange { return .monthDrag(graphical.monthView.pressCount) }
        return nil
    }

    /// Registers the step back to `before` after a change the person made, unless nothing
    /// changed or the change continues the press or drag of the last step.
    func registerUndo(from before: UndoState) {
        let gesture = heldGesture
        if gesture != nil, gesture == lastUndoGesture { return }
        guard allowsUndo, undoState != before, let undoManager else { return }
        lastUndoGesture = gesture
        undoManager.registerUndo(withTarget: self, selector: #selector(undoChange(_:)), object: UndoStep(before))
    }

    /// The undo manager keeps its target unretained, so no step outlives the control's stay in a
    /// window: its steps leave the window's undo manager with it, so Command-Z never reaches a
    /// freed control (#166). A window holds its views, so a view is freed only out of a window.
    public override func viewWillMove(toWindow newWindow: NSWindow?) {
        super.viewWillMove(toWindow: newWindow)
        if newWindow !== window { undoManager?.removeAllActions(withTarget: self) }
    }

    /// Undo or Redo: registers the opposite step, sets the value back and sends the action.
    @objc private func undoChange(_ step: UndoStep) {
        undoManager?.registerUndo(withTarget: self, selector: #selector(undoChange(_:)), object: UndoStep(undoState))
        restore(step.state)
        sendAction(action, to: target)
    }
}
