# Copy and paste

Copy a date out of the field, and paste one into it.

## Overview

The text styles take Copy, Paste and Cut: Command with C, V and X, the app's Edit menu and a context
menu on the field, with the system's own titles. Neither native control has them. They are on by
default, the one exception to «off by default», because they change nothing until the person asks
for them.

- **Copy** writes the date as text, as the field shows it.
- **Paste** reads a text in that format or in ISO 8601, such as `2026-12-08` or
  `2026-12-08T14:30:00Z`, and changes only the parts the field shows. The date is moved inside
  ``MacDatePickerControl/minDate`` and ``MacDatePickerControl/maxDate``, the delegate is asked, and
  the action is sent when the value changed. A text that is no date changes nothing, and the
  system's alert sound plays.
- **Cut** copies and clears, so it exists only in the ``MacDatePickerSelectionKind/optionalDate``
  kind.

No pasteboard type for a date exists, so only text is written.

### Turn them off

Set ``MacDatePickerControl/allowsCopyAndPaste`` to `false`, or in SwiftUI:

```swift
struct ReadOnlyClipboardForm: View {
    @State private var start = Date.now

    var body: some View {
        MacDatePicker("Start", selection: $start)
            .macDatePickerCopyAndPaste(false)
    }
}
```
