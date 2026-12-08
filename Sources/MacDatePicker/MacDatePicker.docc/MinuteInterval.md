# Minute interval

Step the minutes by 5, 10, 15 or another divisor of 60.

## Overview

``MacDatePickerControl/minuteInterval`` comes from `UIDatePicker.minuteInterval`. It takes a
divisor of 60 from 1 to 30; any other value is ignored and the interval stays as it was. The default
of 1 is the native behaviour.

The minute segment of the field, the stepper and the keys step by the interval, and the minute hand
of the clock stops on it while it is dragged.

While ``MacDatePickerControl/roundsToMinuteInterval`` is on, the default,
``MacDatePickerControl/dateValue`` reads rounded down to the interval. The date that was set is
kept, so a later change of the interval loses nothing. The seconds are kept, and the value never
goes below ``MacDatePickerControl/minDate``.

### In SwiftUI

```swift
struct MeetingForm: View {
    @State private var start = Date.now

    var body: some View {
        MacDatePicker(
            "Start",
            selection: $start,
            displayedComponents: .hourAndMinute
        )
        .macDatePickerMinuteInterval(15)
    }
}
```

`macDatePickerMinuteInterval(_:rounds:)` takes `rounds: false` to keep the value as it was set.
