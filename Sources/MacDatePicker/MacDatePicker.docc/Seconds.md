# Seconds

Show and edit the seconds beside the hour and the minute.

## Overview

In AppKit, the seconds are the native `.hourMinuteSecond` element of
``MacDatePickerControl/datePickerElements``.

SwiftUI's `DatePickerComponents.hourMinuteAndSecond` does not exist on macOS, so
`macDatePickerSeconds(_:)` takes its place. A picker that shows no time shows no seconds.

```swift
struct AlarmForm: View {
    @State private var time = Date.now

    var body: some View {
        MacDatePicker(
            "Alarm",
            selection: $time,
            displayedComponents: .hourAndMinute
        )
        .macDatePickerSeconds()
    }
}
```
