# Glossary

The words MacDatePicker and its code use for one thing each.

| Term | Definition | Do not write |
| :--- | :--- | :--- |
| Control | The component as a whole: the typing field and its month grid, on AppKit or SwiftUI. | widget, picker view |
| Typing field | The native `NSDatePicker` text field, in a capsule shape, where a date is typed. | text box, input |
| Month grid | The days of one month, the only part the package draws, shown in a popover. | calendar view, day picker |
| Date rules | The arithmetic and validation behind the month grid, in `MacDatePickerKit`. | logic, helpers |
| Native control | `NSDatePicker` on AppKit and `DatePicker` on SwiftUI, which the package matches. | system picker, stock picker |
| Parameter parity | The control exposes exactly the native control's parameters, with the same names and defaults. | API compatibility |
| Environment parity | The control reacts to every environment value and modifier the native control reacts to. | theming support |
| Native layout | Spacing, sizes, alignment and arrangement taken from the system's metrics for each control size. | custom layout |
