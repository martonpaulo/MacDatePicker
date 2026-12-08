# Marks and unavailable days

Mark days in the month, and refuse the days the person cannot pick.

## Overview

Both come from `UICalendarView` and are off by default.

### Unavailable days

``MacDatePickerControl/canSelectDate`` is called with the first instant of each day the month shows,
inside ``MacDatePickerControl/minDate`` and ``MacDatePickerControl/maxDate``. A refused day is drawn
dimmed, a press on it does nothing, the arrow keys go past it, and assistive technology reads it as
unavailable. Code can still set any date, and the text field does not ask the rule.

### Marks

``MacDatePickerControl/dayMark`` gives a ``MacDatePickerMark`` per day, or `nil`: a dot or an image,
in three sizes, drawn under the day number. The answers are kept, so a redraw asks nothing. Call
``MacDatePickerControl/reloadDayMarks(for:)`` with the days whose mark changed.

```swift
func makeWorkdayPicker() -> MacDatePickerControl {
    let picker = MacDatePickerControl(frame: .zero)
    picker.datePickerStyle = .clockAndCalendar
    picker.datePickerElements = .yearMonthDay
    picker.canSelectDate = { date in
        !Calendar.current.isDateInWeekend(date)
    }
    picker.dayMark = { date in
        let today = Calendar.current.isDateInToday(date)
        return today ? MacDatePickerMark.dot(color: .systemRed) : nil
    }
    return picker
}
```

A mark has no word of its own. Set its `accessibilityLabel` to have assistive technology read it
after the day's date.

### In SwiftUI

`macDatePickerSelectableDates(_:)` and `macDatePickerDayMarks(_:)` are asked again whenever the view
updates, so a rule that depends on the view's state stays current:

```swift
struct WorkdayForm: View {
    @State private var day = Date.now

    var body: some View {
        MacDatePicker(
            "Day",
            selection: $day,
            displayedComponents: .date
        )
        .macDatePickerStyle(.graphical)
        .macDatePickerSelectableDates { date in
            !Calendar.current.isDateInWeekend(date)
        }
        .macDatePickerDayMarks { date in
            let today = Calendar.current.isDateInToday(date)
            return today ? MacDatePickerMark.dot() : nil
        }
    }
}
```
