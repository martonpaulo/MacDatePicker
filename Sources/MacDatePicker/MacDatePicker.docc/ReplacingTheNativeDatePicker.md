# Replacing NSDatePicker and DatePicker

Each member of the native date picker, and where MacDatePicker has it.

## Overview

The members below are those of `docs/parity/macos.json` in the repository, read from Apple's
documentation. A test, `ParitySupersetTests`, fails when the package lacks a member of that list
that is not recorded as an exception.

### SwiftUI

Change `DatePicker` to ``MacDatePicker/MacDatePicker`` and `datePickerStyle(_:)` to
`macDatePickerStyle(_:)`. The arguments stay the same:

```swift
struct ReplacedForm: View {
    @State private var start = Date.now

    var body: some View {
        MacDatePicker(
            "Start",
            selection: $start,
            in: Date.now...,
            displayedComponents: .date
        )
        .macDatePickerStyle(.compact)
    }
}
```

| Native | MacDatePicker |
| :--- | :--- |
| `DatePicker` and each of its initializers: a `LocalizedStringKey`, a `LocalizedStringResource`, a string or a label view; with or without `in:` and a closed, from or through range | ``MacDatePicker/MacDatePicker``, the same initializers |
| `DatePicker.Components`, `DatePickerComponents.date`, `.hourAndMinute` | `MacDatePicker.Components`, the same `DatePickerComponents` type |
| `DatePickerStyle`, its `makeBody(configuration:)`, `Body` and `Configuration` | ``MacDatePickerStyle`` with ``MacDatePickerStyleConfiguration`` |
| `DefaultDatePickerStyle` and `.automatic` | ``MacDefaultDatePickerStyle`` and `.automatic` |
| `FieldDatePickerStyle` and `.field` | ``MacFieldDatePickerStyle`` and `.field` |
| `StepperFieldDatePickerStyle` and `.stepperField` | ``MacStepperFieldDatePickerStyle`` and `.stepperField` |
| `CompactDatePickerStyle` and `.compact` | ``MacCompactDatePickerStyle`` and `.compact` |
| `GraphicalDatePickerStyle` and `.graphical` | ``MacGraphicalDatePickerStyle`` and `.graphical` |
| `View.datePickerStyle(_:)` | `macDatePickerStyle(_:)`: an exception, see below |

The environment acts on the control as it acts on `DatePicker`, measured on macOS 27.2:

- **Followed:** the calendar, the locale, the time zone, the enabled state, the colour scheme,
  `labelsHidden()`, and the control size of the text styles.
- **Ignored, as natively:** the font and the dynamic type size, which change only the label; the
  layout direction, as the order of the parts comes from the locale; the control size of the
  graphical style; and `focusable(false)`.
- **Added:** the selection follows the tint, which the native control ignores.
- **Not measured:** `focused(_:)` and `help(_:)` need a shown window, and the native control was
  measured with none. Both act as they act on any view.

### AppKit

Change `NSDatePicker` to ``MacDatePickerControl``. Each property has the same name, type and
default, and the style, mode and element types are AppKit's own:

| `NSDatePicker` | ``MacDatePickerControl`` |
| :--- | :--- |
| `dateValue`, `timeInterval` | ``MacDatePickerControl/dateValue``, ``MacDatePickerControl/timeInterval`` |
| `minDate`, `maxDate` | ``MacDatePickerControl/minDate``, ``MacDatePickerControl/maxDate`` |
| `datePickerStyle`, `datePickerMode`, `datePickerElements` | ``MacDatePickerControl/datePickerStyle``, ``MacDatePickerControl/datePickerMode``, ``MacDatePickerControl/datePickerElements`` |
| `calendar`, `locale`, `timeZone` | ``MacDatePickerControl/calendar``, ``MacDatePickerControl/locale``, ``MacDatePickerControl/timeZone`` |
| `isBezeled`, `isBordered`, `drawsBackground` | ``MacDatePickerControl/isBezeled``, ``MacDatePickerControl/isBordered``, ``MacDatePickerControl/drawsBackground`` |
| `backgroundColor`, `textColor` | ``MacDatePickerControl/backgroundColor``, ``MacDatePickerControl/textColor`` |
| `presentsCalendarOverlay` | ``MacDatePickerControl/presentsCalendarOverlay`` |
| `delegate` | ``MacDatePickerControl/delegate``, a ``MacDatePickerDelegate`` |
| `NSDatePicker.Style`, `NSDatePicker.Mode`, `NSDatePicker.ElementFlags` | the same types |

The Cocoa bindings of `NSDatePicker` work too: <doc:CocoaBindings>.

### Nibs, subclasses and the delegate

- **A nib or a storyboard.** Set the class of a custom view to ``MacDatePickerControl`` and leave
  its module empty: the class's Objective-C name is `MacDatePickerControl`, with no module, as an
  AppKit class's. It loads with the default values. The archive keeps only what `NSControl`
  stores, such as the frame, so set the date picker's own properties in code, in
  `awakeFromNib()`. This differs from `NSDatePicker`: Interface Builder shows no attribute of
  the date picker, and a nib's `NSDatePicker` whose class is changed keeps none of its settings.
- **A subclass.** The class is `open`, as `NSDatePicker` can be subclassed, and each of its
  properties and methods can be overridden.
- **The delegate.** Its one method is optional, as in `NSDatePickerCellDelegate`.

### The five exceptions

These members are not offered, each for the reason given:

| Native member | Why | What takes its place |
| :--- | :--- | :--- |
| `NSDatePickerCell` | The control is drawn by views and has no cell. | Every property of the cell is on ``MacDatePickerControl``, with the same name. |
| `NSDatePickerCell.init(coder:)` | No cell, as above. | ``MacDatePickerControl`` itself. |
| `NSDatePickerCell.init(textCell:)` | No cell, as above. | ``MacDatePickerControl`` itself. |
| `NSDatePickerCellDelegate.datePickerCell(_:validateProposedDateValue:timeInterval:)` | There is no cell to pass. | ``MacDatePickerDelegate``, whose method takes the control and the proposed values as `inout`. It is optional, as natively: a delegate that does not implement it keeps every value. |
| `View.datePickerStyle(_:)` | A second `datePickerStyle(_:)` would make `.datePickerStyle(.graphical)` ambiguous for a native `DatePicker` in the same app. | `macDatePickerStyle(_:)`. |
