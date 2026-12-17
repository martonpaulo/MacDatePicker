# Glossary

The words MacDatePicker and its code use for one thing each.

| Term | Definition | Do not write |
| :--- | :--- | :--- |
| Control | The component as a whole: the typing field and its month grid, on AppKit or SwiftUI. | widget, picker view |
| Typing field | The field of the text styles, where a date is typed: one segment per part of the date, with the behaviour of the native `NSDatePicker` field and the look of the native text field. The package draws it. | text box, input |
| Month grid | The days of one month, in the look of the iOS calendar: beside the clock in the graphical style, or in the calendar overlay of the text styles, a panel under the field. | calendar view, day picker |
| Date rules | The arithmetic and validation behind the month grid, in `MacDatePickerKit`. | logic, helpers |
| Native control | `NSDatePicker` on AppKit and `DatePicker` on SwiftUI, which the package matches. | system picker, stock picker |
| Parameter parity | The control exposes every parameter of the native control, with the same names and defaults. A capability beyond them is an added parameter with a default, off except for Copy, Paste and Cut. | API compatibility |
| Environment parity | The control reacts to every environment value and modifier the native control reacts to. | theming support |
| Native layout | Spacing, sizes, alignment and arrangement taken from the system's metrics for each control size. | custom layout |
