# Duration field

Edit a length of time in hours, minutes and seconds, with no date and no AM or PM.

## Overview

Neither native control has a field for a length of time on the Mac. The `duration` kind shows
``MacDatePickerControl/duration``, a number of seconds, in the field of the text styles with its
stepper. Every style shows the field, and the plain text field style hides the stepper.

```swift
func makeTimerField() -> MacDatePickerControl {
    let picker = MacDatePickerControl(frame: .zero)
    picker.selectionKind = .duration
    picker.maxDuration = 99 * 3_600 + 59 * 60 + 59
    picker.duration = 25 * 60
    picker.sizeToFit()
    return picker
}
```

In SwiftUI, bind a `TimeInterval` or a `Duration`:

```swift
struct TimerForm: View {
    @State private var length = Duration.seconds(25 * 60)

    var body: some View {
        MacDatePicker(
            "Length",
            duration: $length,
            maxDuration: .seconds(8 * 3_600)
        )
    }
}
```

## The value

- The value stays from 0 to ``MacDatePickerControl/maxDuration``, on a whole second. Without a
  `maxDuration` the longest is 23 hours 59 minutes 59 seconds, and the longest that can be set is
  9,999 hours 59 minutes 59 seconds.
- A step carries into the next larger part, so one second after `0:00:59` gives `0:01:00`, and it
  stops at 0 and at the longest duration.
- The minutes follow ``MacDatePickerControl/minuteInterval``.
- Typed digits fill a part from the left, as in the native field. A digit that cannot start a
  larger value is final at once, so `7` in the minutes gives `07`. A second digit that makes no
  value of the part is dropped: `99` in the hours gives `9`, and `75` in the minutes gives `07`.
  No typed value is clamped to the largest one.
- The action is sent once for each change the person makes. `duration` is key-value observing
  compliant, and the `value` binding reads and writes it as a number of seconds.
- ``MacDatePickerControl/selectedElement`` names the hours, the minutes and the seconds as
  `hour`, `minute` and `second`. Copy writes the text, and Paste reads three numbers.
- The separators and the digits come from the locale. Each part is its own element for assistive
  technology, with the name of its unit and its value.

The delegate, `minDate` and `maxDate` are for dates and take no part.
