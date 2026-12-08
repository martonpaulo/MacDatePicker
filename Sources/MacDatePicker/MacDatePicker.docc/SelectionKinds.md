# Selection kinds

Select a date that can be absent, several separate days, a whole week, or a length of time.

## Overview

The native control selects one date or a range of dates, as ``MacDatePickerControl/datePickerMode``
says. ``MacDatePickerControl/selectionKind`` adds the selections of the iOS calendar. The default
is ``MacDatePickerSelectionKind/native``.

| Kind | As on iOS | The value |
| :--- | :--- | :--- |
| ``MacDatePickerSelectionKind/native`` | | ``MacDatePickerControl/dateValue`` and ``MacDatePickerControl/timeInterval`` |
| ``MacDatePickerSelectionKind/optionalDate`` | `UICalendarSelectionSingleDate` | ``MacDatePickerControl/selectedDate``, `nil` when no date is selected |
| ``MacDatePickerSelectionKind/multipleDates`` | `UICalendarSelectionMultiDate` and `MultiDatePicker` | ``MacDatePickerControl/selectedDates`` |
| ``MacDatePickerSelectionKind/weekOfYear`` | `UICalendarSelectionWeekOfYear` | ``MacDatePickerControl/selectedWeekOfYear`` |
| ``MacDatePickerSelectionKind/duration`` | | ``MacDatePickerControl/duration``, described in <doc:DurationField> |

``MacDatePickerControl/dateValue`` keeps its native meaning in every kind: the day the person last
picked or moved to with the keys.

### A date that can be absent

In the ``MacDatePickerSelectionKind/optionalDate`` kind, Delete and forward Delete clear the date.
A click on the selected day changes nothing, as on `UICalendarView`, unless
``MacDatePickerControl/allowsDeselectingDate`` is on: the click then clears the date and sends the
action once, as a second tap does on iOS when the single-date delegate lets `nil` be selected. In
SwiftUI, `macDatePickerDateDeselection(_:)` turns it on.

### Several days

The month picks days as a Mac list picks rows: a click selects only that day, Command with a click
adds or removes a day, and Shift with a click adds every day up to it. Space or Return adds or
removes the focused day. Each day is the era, year, month and day of the control's calendar.

```swift
func makeDaysPicker() -> MacDatePickerControl {
    let picker = MacDatePickerControl(frame: .zero)
    picker.datePickerStyle = .clockAndCalendar
    picker.datePickerElements = .yearMonthDay
    picker.selectionKind = .multipleDates
    picker.selectedDates = [
        DateComponents(year: 2026, month: 12, day: 24),
        DateComponents(year: 2026, month: 12, day: 31),
    ]
    return picker
}
```

### In SwiftUI

``MacMultiDatePicker`` has the initializers of `MultiDatePicker`, which macOS lacks.
``MacDatePicker/MacDatePicker`` takes a `Binding<Date?>` for an optional date, and `weekOfYear:` for
a week:

```swift
struct TripForm: View {
    @State private var days: Set<DateComponents> = []
    @State private var week = Calendar.current.dateComponents(
        [.yearForWeekOfYear, .weekOfYear],
        from: .now
    )

    var body: some View {
        MacMultiDatePicker("Days", selection: $days)
        MacDatePicker("Week", weekOfYear: $week)
    }
}
```

For an optional date, see <doc:FieldFormat>.
