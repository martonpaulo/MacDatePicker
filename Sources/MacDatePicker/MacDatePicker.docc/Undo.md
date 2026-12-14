# Undo and redo

Let the person undo and redo each change they make in the picker.

## Overview

With ``MacDatePickerControl/allowsUndo`` on, each change the person makes registers one step on the
responder chain's `undoManager`, as `NSTextView.allowsUndo` does for a text view. Command-Z,
Shift-Command-Z and the Undo and Redo items of the app's Edit menu reach it. Neither native control
has it, so it is off by default, as that property of a text view made in code.

- One step for each change: a committed segment value, a step of a segment, Cut, Paste, Delete, a
  picked day and a moved clock hand. A held stepper press and a drag are one step.
- Undo sets the value from before the change, tells the key-value observers and sends the action.
  Redo sets the value again.
- A value set in code, such as ``MacDatePickerControl/dateValue``, registers nothing, as Apple's
  controls do.
- A picker that leaves its window takes its steps off the window's undo manager, so Command-Z
  after a closed sheet or a removed view never reaches it.

The step has no name of its own, so the Edit menu shows the system's «Undo» and «Redo».

### Turn it on

Set ``MacDatePickerControl/allowsUndo`` to `true`, or in SwiftUI:

```swift
struct UndoableForm: View {
    @State private var start = Date.now

    var body: some View {
        MacDatePicker("Start", selection: $start)
            .macDatePickerUndo()
    }
}
```
