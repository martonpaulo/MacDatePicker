# Selected element

Read and set the segment of the field that the keys change.

## Overview

``MacDatePickerControl/selectedElement`` is the segment of the text styles that the keys, the
stepper and typed digits change: a ``MacDatePickerElement`` such as `.day` or `.hour`. Neither
native control has it. It is `nil` in the graphical style, which has no segments.

A text style always has a selected segment, the first in reading order until another is selected,
and marks it only while the field has the focus. Setting a segment the field does not show, or
`nil`, changes nothing. So a form can open ready to type the day:

```swift
func focusDay(
    of picker: MacDatePickerControl,
    in window: NSWindow
) -> Bool {
    picker.datePickerElements = .yearMonthDay
    picker.selectedElement = .day
    return window.makeFirstResponder(picker)
}
```

``MacDatePickerControl/selectedElementDidChange`` is called when the person selects another segment,
with the pointer, the keys or assistive technology; a segment selected by code calls nothing. An
observer of the key `selectedElement` is told once for each change, whoever made it.

### In SwiftUI

`macDatePickerSelectedElement(_:)` binds the segment both ways:

```swift
struct DayFirstForm: View {
    @State private var date = Date.now
    @State private var element: MacDatePickerElement? = .day

    var body: some View {
        MacDatePicker(
            "Date",
            selection: $date,
            displayedComponents: .date
        )
        .macDatePickerSelectedElement($element)
    }
}
```
