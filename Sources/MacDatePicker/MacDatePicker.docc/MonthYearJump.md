# Month and year jump

Go to a distant month in one click.

## Overview

With ``MacDatePickerControl/allowsMonthYearJump`` on, the month and the year of the title of the
graphical style are two pop-up buttons, the Mac form of the two wheels of the iOS calendar. A click
on the month opens the months of the year shown, and a click on the year, or on the symbol beside
it, opens the years. Each is a flat list of the months or years inside
``MacDatePickerControl/minDate`` and ``MacDatePickerControl/maxDate``, and opens with the checked
item over its part, as a pop-up button opens. Assistive technology reads two pop-up buttons. The
calendar that a text style opens under its field with
``MacDatePickerControl/presentsCalendarOverlay`` has the same title, as the compact
`UIDatePicker` opens the inline one. It is off by default, as the native control has no such menu.

With the month focused, the Space key opens the list of months, as Space opens a focused pop-up
button.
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
