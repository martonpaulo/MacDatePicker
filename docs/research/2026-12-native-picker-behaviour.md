# How the native graphical date picker behaves

Status: current, observed on macOS 27.2 on 2026-12-08. The clock is not observed yet.

Type: research

What `NSDatePicker` in the `clockAndCalendar` style does where Apple's headers are silent. Each
row was observed by running the control in a window and sending it the event, then reading
`dateValue` and `timeInterval`. Keys were sent to the control directly. Pointer events were real
ones, posted to the screen: the control ignores a mouse event made in code. MacDatePicker's month view follows the rows marked «followed».

## Keyboard, single mode

The start is 17 December 2026, 15:30.

| Key | Result | MacDatePicker |
| :--- | :--- | :--- |
| Left, Right | One day back or forward. The time of day stays. | followed |
| Up, Down | One week back or forward. The time of day stays. | followed |
| Right on the last day of the month | The first day of the next month, and that month is shown. | followed |
| Right on `maxDate` | Nothing changes. | followed |
| Home, End, Page Up, Page Down | Nothing changes. | followed |
| Space, Return | Nothing changes. | followed |
| Shift, Option or Command with an arrow | The same as the arrow alone. | followed |

## Keyboard, range mode

| Key | Result | MacDatePicker |
| :--- | :--- | :--- |
| An arrow alone | Moves the start by a day or a week and keeps a range of no length. | followed |
| Shift with Right | Keeps the start and makes the range one day longer (`timeInterval` of one day). | followed |

## Accessibility tree

The control is one `AXDateTimeArea` whose value is the date. Its only children are three buttons
with no label: the two arrows and the dot. The days are not exposed as elements.

MacDatePicker differs on purpose: each day is a button with its full date, and the three
navigation buttons carry the month they lead to. `docs/product.md` asks for it.

## Pointer

The start is 17 December 2026, 15:30, with December shown.

| Action | Result | MacDatePicker |
| :--- | :--- | :--- |
| Click a day of the month | Selects it. The time of day stays. | followed |
| Click a day of the month before or after | Shows that month. The date does not change. | followed |
| Click an arrow | Shows the month before or after. The date does not change. | followed |
| Click the dot | The date does not change. | followed: it shows the selection's month |
| Click the title | Nothing changes. | followed, until the month and year extension |
| Range mode: drag from the 8th to the 31st | A range from the 8th, 23 days long. | followed |
| Range mode: drag backward, 19th to 15th | A range from the 15th, 4 days long. | followed |
| Range mode: click the 24th, then Shift click the 8th | A range from the 8th, 16 days long. | followed |
| Range mode: a plain click after a range | One day, a range of no length. | followed |
| Range mode: drag from the 8th onto 2 January | The range falls back to the 8th alone. | different: the range stays at the last day of the month the drag reached |

## The clock's keys

Observed with the clock alone (`hourMinuteSecond`) and with the calendar beside it.

| Key | Result | MacDatePicker |
| :--- | :--- | :--- |
| Left, Right, Up, Down | Change the day, by a day or a week, even when no calendar is shown. | different: see below |
| Tab, a digit, a letter | Nothing changes. | followed |

The native clock has no key that changes the time. MacDatePicker differs on purpose, so the time
can be set without a pointer: Up and Down step the active hand, and Left and Right choose the hand.

## The clock's pointer

The start is 15:30:20.

| Action | Result | MacDatePicker |
| :--- | :--- | :--- |
| Click a numeral or the empty face | Nothing changes. | followed |
| Drag the minute hand's tip to nine | 15:44: the minutes follow the pointer and the hour stays. | followed |
| Drag the hour hand's tip to twelve | 12:30 in the afternoon: the minutes and the half of the day stay. | followed |
| Click the second hand | Nothing changes. | followed |
| Click PM | Nothing changes. | different: a click changes between AM and PM |

## Not observed yet

- The focus ring, and Tab between the calendar and the clock.
- Arrow keys while a month without the selection is shown.
- Whether the hour hand, dragged past twelve, changes between AM and PM.
