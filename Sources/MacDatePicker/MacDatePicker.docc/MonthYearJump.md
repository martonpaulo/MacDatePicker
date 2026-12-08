# Month and year jump

Go to a distant month in one click.

## Overview

With ``MacDatePickerControl/allowsMonthYearJump`` on, a click on the month title of the graphical
style opens a menu of the months and years inside ``MacDatePickerControl/minDate`` and
``MacDatePickerControl/maxDate``. It is off by default, as the native control has no such menu.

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

### The visible month

``MacDatePickerControl/visibleDateComponents`` reads and sets the month the graphical style
shows, as `UICalendarView.visibleDateComponents`: its era, year and month, with the calendar.
Setting it keeps the selection. A month outside ``MacDatePickerControl/minDate`` and
``MacDatePickerControl/maxDate`` shows the nearest allowed month, where `UICalendarView` raises an
exception. ``MacDatePickerControl/visibleDateComponentsDidChange`` is called when the person shows
another month, and a month set in code calls nothing.

In SwiftUI, `macDatePickerVisibleDateComponents(_:)` binds it:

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
