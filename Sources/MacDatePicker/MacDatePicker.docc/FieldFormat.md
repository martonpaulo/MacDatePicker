# Field format and empty value

Write the date of the text styles in another layout, and let the field hold no date.

## Overview

Neither native control has these two capabilities, and both are off by default. The field then
writes the locale's own date, with two digits for the day and the month.

### Field format

``MacDatePickerControl/fieldFormat`` takes a ``MacDatePickerFieldFormat``. Each choice is `nil` or
off by default:

| Choice | Effect |
| :--- | :--- |
| `leadingZeros` | Two digits for the day, the month and the hour, such as «03/09», or one with `false`. With `nil` the day and the month have two, and the hour keeps what the locale writes. |
| `weekday` | The name of the day beside the date, `.abbreviated` or `.wide`. It is a segment: a step on it moves the day. |
| `hourCycle` | A `.twelveHour` or `.twentyFourHour` clock, whatever the person's system setting. |
| `showsYearAlone` | The year alone. For a month and a year, set `datePickerElements` to `.yearMonth` instead. |

The order of the segments, the separators and every word stay those of the locale, and every
segment stays editable. The graphical style ignores the format.

### Empty value

With ``MacDatePickerControl/selectionKind`` set to ``MacDatePickerSelectionKind/optionalDate``,
``MacDatePickerControl/selectedDate`` can be `nil`. The field then shows dashes for each segment and
keeps its size. Forward Delete clears the date at once; Delete clears it when the selected segment
has no digit left. A step or a typed value starts from today.

```swift
func makeDueDateField() -> MacDatePickerControl {
    let picker = MacDatePickerControl(frame: .zero)
    picker.datePickerElements = [.yearMonthDay, .hourMinute]
    picker.fieldFormat = MacDatePickerFieldFormat(
        leadingZeros: true,
        weekday: .abbreviated,
        hourCycle: .twentyFourHour
    )
    picker.selectionKind = .optionalDate
    picker.selectedDate = nil
    return picker
}
```

### In SwiftUI

A binding to an optional date gives the empty value, and `macDatePickerFieldFormat(_:)` gives the
format:

```swift
struct DueDateForm: View {
    @State private var due: Date?
    private let format = MacDatePickerFieldFormat(leadingZeros: true)

    var body: some View {
        MacDatePicker(
            "Due",
            selection: $due,
            displayedComponents: .date
        )
        .macDatePickerFieldFormat(format)
    }
}
```
