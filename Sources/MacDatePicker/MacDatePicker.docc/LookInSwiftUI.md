# The look in SwiftUI

Give a picker the frame and the colours that AppKit's control has and SwiftUI's lacks.

## Overview

`DatePicker` has no bezel, border, background or text colour of its own. The modifiers below set
the properties of ``MacDatePickerControl`` with those names, for every picker inside a view:

| Modifier | AppKit property | Default |
| :--- | :--- | :--- |
| `macDatePickerBezeled(_:)` | ``MacDatePickerControl/isBezeled`` | the bezel, as natively |
| `macDatePickerBordered(_:)` | ``MacDatePickerControl/isBordered`` | no border |
| `macDatePickerBackground(_:)` | ``MacDatePickerControl/drawsBackground`` and ``MacDatePickerControl/backgroundColor`` | no background |
| `macDatePickerTextColor(_:)` | ``MacDatePickerControl/textColor`` | the control's own colour |

The control has one frame at a time, as natively: a border replaces the bezel, so
`macDatePickerBordered()` needs no `macDatePickerBezeled(false)`, and the order of the two modifiers
does not matter. A background is drawn only without the bezel.

The selection follows `tint(_:)`, as ``MacDatePickerControl/tintColor`` does in AppKit, and is the
system accent colour without one. The native control ignores the tint in the field and in the
graphical style, so this is an addition. In the month, the selected day is a filled circle of the
tint, and today is a light circle of the tint behind its number, which keeps the text colour so
that it reads at 4.5:1 or more with any tint, as in Apple's iOS calendar. `controlSize(_:)` gives
the text styles the font and the size of a native text field of that control size, and the native
stepper, and changes nothing in the graphical style, as natively. In a `Form` of the grouped style
the stepper stands inside the field's box. `focusEffectDisabled()` removes the focus ring. `font(_:)` and the dynamic type size change only the
label, and the layout direction changes nothing, as natively.

```swift
struct PlainForm: View {
    @State private var start = Date.now

    var body: some View {
        MacDatePicker(
            "Start",
            selection: $start,
            displayedComponents: .date
        )
        .macDatePickerBordered()
        .macDatePickerBackground(Color(nsColor: .textBackgroundColor))
        .macDatePickerTextColor(.secondary)
        .tint(.orange)
        .controlSize(.small)
    }
}
```
