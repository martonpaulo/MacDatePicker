# Right to left and calendars

Show a date in any calendar Foundation has, in a right-to-left language too.

## Overview

The control resolves one calendar from ``MacDatePickerControl/calendar``,
``MacDatePickerControl/locale`` and ``MacDatePickerControl/timeZone``, or from the person's own
settings when they are `nil`. The order of the parts, the separators, the words, the digits and the
first day of the week all come from Foundation. Some calendars add a part, such as the era of the
Japanese calendar.

- **The field** follows the writing direction of the locale. In a right-to-left language, its
  segments are drawn from the right, and the left and right arrow keys move between them in the
  order they are drawn.
- **The month** follows the layout direction of its view: from the right in a right-to-left layout,
  with the arrows of the month title mirrored.

```swift
func makeHijriPicker() -> MacDatePickerControl {
    let picker = MacDatePickerControl(frame: .zero)
    picker.calendar = Calendar(identifier: .islamicUmmAlQura)
    picker.locale = Locale(identifier: "ar_SA")
    picker.datePickerElements = .yearMonthDay
    return picker
}
```

### In SwiftUI

``MacDatePicker/MacDatePicker`` takes the calendar, the locale and the layout direction from the
environment, as `DatePicker` does:

```swift
struct HebrewCalendarForm: View {
    @State private var date = Date.now

    var body: some View {
        MacDatePicker(
            "Date",
            selection: $date,
            displayedComponents: .date
        )
        .environment(\.calendar, Calendar(identifier: .hebrew))
        .environment(\.locale, Locale(identifier: "he_IL"))
        .environment(\.layoutDirection, .rightToLeft)
    }
}
```

How the time zone changes what is shown is in <doc:TimeZones>.
