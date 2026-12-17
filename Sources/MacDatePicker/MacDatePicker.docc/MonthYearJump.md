# Month and year jump

Go to a distant month in one click.

## Overview

With ``MacDatePickerControl/allowsMonthYearJump`` on, as it is by default, the month and the year of the title of the
graphical style are two pop-up buttons, the Mac form of the two wheels of the iOS calendar. A click
on the month opens the months of the year shown, and a click on the year, or on the symbol beside
it, opens the years. Each is a flat list of the months or years inside
``MacDatePickerControl/minDate`` and ``MacDatePickerControl/maxDate``, and opens with the checked
item over its part, as a pop-up button opens. Assistive technology reads two pop-up buttons, named
with the full month and the year with its era, also where the title is drawn in a shorter form;
the list of years keeps the era. The
calendar that a text style opens under its field with
``MacDatePickerControl/presentsCalendarOverlay`` has the same title, as the compact
`UIDatePicker` opens the inline one. Turn it off for a plain title, as the native control has.

With the month focused, the Space key opens the list of months, as Space opens a focused pop-up
button.
In the ``MacDatePickerSelectionKind/multipleDates`` kind Space keeps its meaning: it adds or
removes the focused day.

A field of a month and a year alone needs no extension: it is the native `.yearMonth` element set
of ``MacDatePickerControl/datePickerElements``.

### Without the jump, in SwiftUI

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
        .macDatePickerMonthYearJump(false)
    }
}
```

### The visible month

``MacDatePickerControl/visibleDateComponents`` reads and sets the month the graphical style
shows, as `UICalendarView.visibleDateComponents`: its era, year and month, with the calendar.
Setting it keeps the selection. A month outside ``MacDatePickerControl/minDate`` and
``MacDatePickerControl/maxDate`` shows the nearest allowed month, where `UICalendarView` raises an
exception. ``MacDatePickerControl/visibleDateComponentsDidChange`` is called when the person shows
another month, and a month set in code calls nothing.

In SwiftUI, `macDatePickerVisibleDateComponents(_:)` binds it. The binding is written when the
person shows another month, and when a selection the app sets shows another month, so the
binding and the grid agree after every update:

```swift
struct PlannerMonth: View {
    @State private var day = Date.now
    @State private var month = DateComponents()

    var body: some View {
        MacDatePicker(
            "Day",
            selection: $day,
            displayedComponents: .date
        )
        .macDatePickerStyle(.graphical)
        .macDatePickerVisibleDateComponents($month)
        Button("January 2027") {
            month = DateComponents(year: 2027, month: 1)
        }
    }
}
```
