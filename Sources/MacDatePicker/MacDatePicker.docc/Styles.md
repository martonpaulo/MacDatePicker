# Styles and custom styles

Choose one of the five system styles, or write a style of your own.

## Overview

`macDatePickerStyle(_:)` sets the style of every ``MacDatePicker/MacDatePicker`` inside a view, as
`datePickerStyle(_:)` does for `DatePicker`. The default is ``MacDefaultDatePickerStyle``.

| Style | Shorthand | What it shows | AppKit |
| :--- | :--- | :--- | :--- |
| ``MacDefaultDatePickerStyle`` | `.automatic` | A field with a stepper, as `DatePicker` shows on macOS. | `.textFieldAndStepper` |
| ``MacFieldDatePickerStyle`` | `.field` | An editable field. | `.textField` |
| ``MacStepperFieldDatePickerStyle`` | `.stepperField` | A field with a stepper that moves the selected part. | `.textFieldAndStepper` |
| ``MacCompactDatePickerStyle`` | `.compact` | A field with a stepper, the same control as `.stepperField`, as natively. | `.textFieldAndStepper` |
| ``MacGraphicalDatePickerStyle`` | `.graphical` | The month, the clock, or both. | `.clockAndCalendar` |

The field looks like a native text field, and the stepper like the native one. In a `Form` of the
grouped style the stepper stands inside the field's box, as in SwiftUI's number field with arrows.

Each of the four text styles shows the month in a pop-up while a date part is selected, as the
`NSDatePicker` that SwiftUI makes for the native style: SwiftUI turns
``MacDatePickerControl/presentsCalendarOverlay`` on in all of them.

The clock of the graphical style takes keys when it has the focus. The native clock has none, so
they follow the iOS time control: Up and Down step the active hand, Left and Right choose the hour
or the minute hand, and the first letter of the locale's AM or PM symbol, such as `a` or `p` in
English, sets that half of the day.

In AppKit, set ``MacDatePickerControl/datePickerStyle`` to the `NSDatePicker.Style` in the last
column. `presentsCalendarOverlay` is off there until the app turns it on, as on `NSDatePicker`.

### Write a style of your own

A type that conforms to ``MacDatePickerStyle`` builds its view in `makeBody(configuration:)` from a
``MacDatePickerStyleConfiguration``: the label, the selection, the limits and the displayed
components. It can place a system style inside its own layout:

```swift
struct LabelAboveStyle: MacDatePickerStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading) {
            configuration.label
                .font(.headline)
            MacGraphicalDatePickerStyle()
                .makeBody(configuration: configuration)
                .labelsHidden()
        }
    }
}

struct StyledForm: View {
    @State private var start = Date.now

    var body: some View {
        MacDatePicker(
            "Start",
            selection: $start,
            displayedComponents: .date
        )
        .macDatePickerStyle(LabelAboveStyle())
    }
}
```

A style that places a ``MacDatePicker/MacDatePicker`` in its own body never ends, because that
picker takes the same style again. Place a system style's `makeBody(configuration:)` instead.
