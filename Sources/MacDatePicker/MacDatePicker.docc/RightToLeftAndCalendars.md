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
- **The month** follows the writing direction of the locale too: in a right-to-left language, its
  days run from the right, with the arrows of the month title mirrored.
- **The title of the month** writes the month in full and the year, with the era where the
  calendar writes one, in Foundation's format for the locale. A title that has no room beside the
  arrows takes the locale's short month name, then loses its era, and only then is cut with an
  ellipsis. The font is the same in each form, and assistive technology always reads the full
  title with its era.

The layout direction of the view moves nothing, as natively: the order of the parts comes from the
locale alone ([#22](https://github.com/martonpaulo/MacDatePicker/issues/22)).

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

``MacDatePicker/MacDatePicker`` takes the calendar and the locale from the environment, as
`DatePicker` does. The layout direction in the sample changes nothing; the Hebrew locale alone puts
the month from the right:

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
