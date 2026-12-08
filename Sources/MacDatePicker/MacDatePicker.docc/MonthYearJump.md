# Month and year jump

Go to a distant month in one click.

## Overview

With ``MacDatePickerControl/allowsMonthYearJump`` on, a click on the month title opens a menu of
the months and years inside ``MacDatePickerControl/minDate`` and ``MacDatePickerControl/maxDate``.
It works in the month of the graphical style and in the calendar that a text style opens under its
field with ``MacDatePickerControl/presentsCalendarOverlay``, the same calendar, as the compact
`UIDatePicker` opens the inline one. It is off by default, as the native control has no such menu.

A field of a month and a year alone needs no extension: it is the native `.yearMonth` element set
of ``MacDatePickerControl/datePickerElements``.

### In SwiftUI

```swift
struct BirthdayForm: View {
    @State private var birthday = Date.now

    var body: some View {
        MacDatePicker(
            "Birthday",
            selection: $birthday,
            in: ...Date.now,
            displayedComponents: .date
        )
        .macDatePickerStyle(.graphical)
        .macDatePickerMonthYearJump()
    }
}
```
