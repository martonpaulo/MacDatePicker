# How the native graphical date picker behaves

Status: current, observed on macOS 27.2 on 2026-12-08. Pointer behaviour is not observed yet.

Type: research

What `NSDatePicker` in the `clockAndCalendar` style does where Apple's headers are silent. Each
row was observed by running the control in a window and sending it the event, then reading
`dateValue` and `timeInterval`. MacDatePicker's month view follows the rows marked «followed».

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

## Not observed yet

- A click on a day of the month before or after.
- Dragging across days in range mode, and a Shift click.
- The focus ring, and Tab between the calendar and the clock.
- The clock's keys and dragging its hands.
