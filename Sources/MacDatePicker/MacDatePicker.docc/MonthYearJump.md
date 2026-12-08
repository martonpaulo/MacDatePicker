# Month and year jump

Go to a distant month in one click.

## Overview

With ``MacDatePickerControl/allowsMonthYearJump`` on, a click on the month title of the graphical
style opens a menu of the months and years inside ``MacDatePickerControl/minDate`` and
``MacDatePickerControl/maxDate``. It is off by default, as the native control has no such menu.

With the month focused, the Space key opens the same menu, as Space opens a focused pop-up button.
In the ``MacDatePickerSelectionKind/multipleDates`` kind Space keeps its meaning: it adds or
removes the focused day.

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
