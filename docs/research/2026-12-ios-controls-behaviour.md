# How the iOS date controls behave

Status: current, observed on 2026-12-08 in the UIKit that Mac Catalyst runs on macOS 27.2 (it reports iPadOS 27.2). Not observed in an iOS simulator: no iOS runtime is installed.

Type: research

What `UIDatePicker` and `UICalendarView` do with the capabilities that macOS lacks, where
[Apple's documentation](2026-12-apple-documentation.md) is silent. MacDatePicker gives each
capability a Mac form, so this note records what the controls do, not how they look.

## Contents

- [How each row was observed](#how-each-row-was-observed)
- [`UIDatePicker`: the minute interval](#uidatepicker-the-minute-interval)
- [`UIDatePicker`: the countdown](#uidatepicker-the-countdown)
- [`UIDatePicker`: year and month](#uidatepicker-year-and-month)
- [`UICalendarView`: one date](#uicalendarview-one-date)
- [`UICalendarView`: several dates](#uicalendarview-several-dates)
- [`UICalendarView`: a week](#uicalendarview-a-week)
- [`UICalendarView`: the available range and the visible month](#uicalendarview-the-available-range-and-the-visible-month)
- [`UICalendarView`: decorations](#uicalendarview-decorations)
- [Not observed](#not-observed)

## How each row was observed

`xcrun simctl list runtimes` is empty on this Mac, and nothing was downloaded. The probes are
instead two small command-line programs built for Mac Catalyst (`-target arm64-apple-ios26.0-macabi`)
against the macOS 27.2 SDK. They create the controls with no application, no window and no event,
set properties, and read them back. The sources are in `.scratch/prototypes/internals-study/ios/`,
which Git ignores.

| Code | Method |
| :--- | :--- |
| P | A property set in code, then read back. |
| L | `layoutIfNeeded()` on a 375 pt wide view with no window, then the day cells read from the view tree: their count, their day number and `isSelected`. |
| D | The calendar's collection view asked directly, as it asks its own delegate on a tap: `shouldSelectItemAt`, `didSelectItemAt`, `shouldDeselectItemAt`, `didDeselectItemAt`. This is not a real tap. |
| H | A comment in the UIKit header of the SDK. |

Mac Catalyst runs the iPad's UIKit, so the rules for values are expected to be the same on iOS.
That stays an assumption until a simulator run confirms it.

The calendar is Gregorian, UTC, `en_US`. Dates are in December 2026 unless a row says otherwise.

## `UIDatePicker`: the minute interval

The interval is 15 unless a row says otherwise. The rows are the same in the wheels, compact and
inline styles, and in the `time` and `dateAndTime` modes.

| Observation | How | MacDatePicker should |
| :--- | :--- | :--- |
| With `roundsToMinuteInterval` on, `date` reads rounded down, never up and never to the nearest: 10:07 and 10:08 read 10:00, 10:52 and 10:53 read 10:45, 23:59 reads 23:45. | P | Round down to the interval. Rounding never moves the hour or the day. |
| The seconds are kept: 10:07:29 reads 10:00:29. | P | Keep the seconds when rounding the minutes. |
| With `roundsToMinuteInterval` off, `date` reads exactly what was set. | P | The same. |
| The rounding is done when `date` is read. The date that was set is kept: 10:07:20 reads 10:00:20 with interval 15, and 10:07:20 again after the interval goes back to 1 or the rounding is turned off. | P | Store the date as given and round on the way out, so a later change of the interval loses nothing. |
| `setDate(_:animated:)` rounds the same way as the property. | P | One rule for both setters. |
| Setting the interval or the date in code sends no `valueChanged`. | P, with a target on the control | A change made in code sends no action, as on macOS. |
| The values 1, 2, 3, 4, 5, 6, 10, 12, 15, 20 and 30 are accepted. | P | Accept the divisors of 60 up to 30. |
| A value that is not accepted (0, 7, 45, 60, a negative number) changes nothing: the interval keeps its value from before, 15 in the test. The documentation says «the default is used». | P | Keep the interval from before and do not raise. |
| With a maximum of 10:40 and interval 30, a set of 10:50 or 10:44 reads 10:30: clamped to the maximum, then rounded down. | P | Clamp, then round down. |
| With a minimum of 10:10 and interval 30, a set of 10:05 reads 10:10: the minimum itself, which is not on the interval. | P | Never round below the minimum: the minimum wins over the interval. |
| A minimum set later than the maximum is stored as given, and the limits stop applying: a date outside both reads back unchanged. | P | Treat a minimum after the maximum as no limits, and do not raise. |
| The interval also applies in the year-and-month mode: 10:07:20 reads 10:00:20. | P | Apply the rounding to the time of day in every mode. |

## `UIDatePicker`: the countdown

Mode `countDownTimer`, with no window.

| Observation | How | MacDatePicker should |
| :--- | :--- | :--- |
| `countDownDuration` reads rounded down to a whole minute: 3,599 reads 3,540 and 86,399 reads 86,340. | P | Hold whole minutes only. |
| The least value read is 60: a set of 0, 1, 59 or a negative number reads 60. Outside the countdown mode the property reads 0, its documented default. | P | The countdown's minimum is one minute, or one interval. |
| The largest value is 86,340 (23 hours 59 minutes). A set of 86,400 or more reads 60: it is not clamped to the largest value. | P | Differ: clamp a too large value to 23:59. Falling back to one minute looks like a defect. |
| With `minuteInterval` 5, the value reads rounded down to 5 minutes, and the least value is 300: a set of 420 reads 300, and 86,340 reads 86,100. | P | Round the duration down to the interval; the minimum is one interval. |
| `roundsToMinuteInterval` off changes nothing in the countdown: the value is still rounded. | P | The same. |
| Setting `date` in the countdown mode changes the duration to that date's time of day: 10:07 gives 36,420. | P | Keep the date and the duration as two values that do not write each other. This link is a side effect of the wheels. |

## `UIDatePicker`: year and month

| Observation | How | MacDatePicker should |
| :--- | :--- | :--- |
| `date` keeps the day and the time that were set: 17 December 10:07:20 reads back the same. | P | Changing the month or year keeps the day (clamped to the month's length) and the time. |
| The limits are applied to the full date, not to the month: with a minimum of 10 June, a set of 5 June reads 10 June. | P | The same clamp as in the other modes. |
| With the compact style, setting the mode and laying the control out raised nothing while the control had no window. The documentation says an exception is raised. | P | Raise nothing, as the documentation note already decides. |
| The fitting size of the wheels is 320 x 216. | P (`sizeThatFits`) | Nothing: the Mac form is a field. |

## `UICalendarView`: one date

`UICalendarSelectionSingleDate`.

| Observation | How | MacDatePicker should |
| :--- | :--- | :--- |
| A second tap on the selected date does not clear it by default. The view asks the delegate `canSelectDate` with `nil`, and the default answer for `nil` is no. | H, D | The optional date extension needs its own switch for «a second click clears». Off by default. |
| When the delegate answers yes for `nil`, the second tap clears the date and `didSelectDate` is called with `nil`. | D | With the switch on, a click on the selected day clears it and reports `nil`. |
| A tap on a date that the delegate refuses selects nothing and calls nothing. | D | The same. |
| The delegate is asked `canSelectDate` for each day shown, at layout. | L | Ask once per visible day and keep the answers until the month or the rule changes. |
| A date set in code is not checked with the delegate: a refused date becomes the selection, and `didSelectDate` is not called. | P | The same as `NSDatePicker`: code may set any date, and only the person's changes are validated. |
| A date set in code in another month makes that month the visible one. | P | Show the month of a date set in code, as the native macOS picker does. |
| The selected date is kept as given: an hour stays in the components, and the view's calendar is added. | P | Compare days by year, month and day only. |
| A new `availableDateRange` that leaves the selected date outside clears the selection. | P | Differ with care: `NSDatePicker` clamps instead. With an optional date, clearing is the iOS behaviour; with a required date, clamp. |
| After that, a date outside the range can still be set in code. | P | Differ: clamp or refuse a date outside the range in one place, for every setter. |

## `UICalendarView`: several dates

`UICalendarSelectionMultiDate`.

| Observation | How | MacDatePicker should |
| :--- | :--- | :--- |
| `selectedDates` is an array and keeps the order given in code. A tapped date is added at the end. | P, D | Report the days in the order they were selected. SwiftUI's `MultiDatePicker` uses a set, so offer the set and keep the order inside. |
| A date given twice in code stays twice in the array. | P | Differ: keep each day once. |
| A tap on a selected date removes it and calls `didDeselectDate`. A tap on another adds it and calls `didSelectDate`. | D | The same, with a click. |
| A date that the delegate starts to refuse after it was selected stays selected, also after a new layout. | P, L | Keep it selected until the app removes it, and draw it as selected. |
| A refused date set in code is accepted. | P | The same as for one date. |
| A new `availableDateRange` removes the selected dates outside it. | P | The same: a day outside the limits cannot stay selected. |
| A tapped date holds the era, year, month, day and the calendar. | D | Give the same components. |

## `UICalendarView`: a week

`UICalendarSelectionWeekOfYear`.

| Observation | How | MacDatePicker should |
| :--- | :--- | :--- |
| The week is marked as seven day cells in one row. For 17 December 2026 they are 13 to 19 with a calendar whose week starts on Sunday, 14 to 20 with Monday, and 12 to 18 with Saturday. | L | Mark the seven days of `Calendar.dateInterval(of: .weekOfYear, for:)`, which gives the same days. |
| The row of the grid starts on the calendar's first weekday, so the week is always one full row. | L | The same. |
| A week that starts in the month before is marked across both months: 29 and 30 November with 1 to 5 December. The grid then has November's rows, so the visible month became the one where the week starts. | P, L | Mark the days of the other month too. Do not move the visible month when the selected week is already on screen. |
| A tap on any day selects that day's week and calls `didSelectWeekOfYear`. A tap on another day of the selected week changes nothing and calls nothing. | D | The same, with a click. |
| The value reads back with the era, the week of the year, the year for that week, and the calendar. | P | Give the week as those components. |
| A week number that does not exist is normalised: week 60 of 2026 reads week 8 of 2027. | P | Normalise through `Calendar` in the same way. |
| Components with only a year, month and day are accepted and become that day's week. | P | Accept a day as a way to name its week. |

## `UICalendarView`: the available range and the visible month

| Observation | How | MacDatePicker should |
| :--- | :--- | :--- |
| Setting a visible month outside the range raises `NSInternalInconsistencyException`: «Unable to set a visible month that is before the minimum or after the maximum date.» | P | Differ: clamp to the nearest month of the range and raise nothing, as the documentation note already decides. |
| Setting a range that leaves the visible month outside moves the visible month into the range: from December 2026 to June 2027 for a range of June 2027. | P | The same. |
| `visibleDateComponents` reads the era, year and month, with the calendar. A day given in the set is dropped. | P | The visible month is a month, never a day. |
| Components with no calendar are read in the view's calendar. Components of another calendar are converted: 7 Tevet 5787 gives December 2026. | P | The same. |
| A visible month set in code does not call `didChangeVisibleDateComponentsFrom`. | P, H | Report only the person's changes, or report every change with its cause; decide once for every observer. |
| The grid has as many rows as the month needs: 28 cells for February 2026, 35 for December 2026, 42 for May 2027. The view's fitting height stays the same and the rows get lower (69.5 pt, then 58 pt). | L | Differ: keep six rows, as the native macOS picker does, so nothing moves between months. |

## `UICalendarView`: decorations

| Observation | How | MacDatePicker should |
| :--- | :--- | :--- |
| The delegate returns one decoration or none for a date. There is no list. | H | One mark per day. |
| A decoration is a circle with a colour and a size, an image with a colour and a size, or a custom view. The default is a circle in the system fill colour at the medium size. | H | The same three kinds, with the same defaults. |
| The circle is 8.5 pt at small, 10.5 pt at medium and 13 pt at large, in a 53.5 pt wide day cell. | L | Use them as the ratios of the three sizes: about 0.8, 1 and 1.25. The Mac sizes come from the package's own day cell. |
| An image at the large size keeps its own shape: a star is 18.5 x 17 pt. | L | Fit the image in a box by its longer side. |
| A custom view is asked for once and gets its own fitting size: a 135 pt wide label in a 53.5 pt cell. The header says it is clipped to its parent and takes no input. | L, H | Clip a custom mark to the day cell and let clicks pass through it. |
| The delegate is asked once for each day cell at layout, the empty cells of other months too. | L | Ask only for the days shown. |
| `reloadDecorations(forDateComponents:animated:)` with one date asks the delegate once. | L | Redraw only the days named. |
| With `wantsDateDecorations` off the view is 115 pt lower (371.5 against 486.5 pt at 375 pt wide). The room for decorations is kept under every day, with or without a decoration. | L | Keep the room for marks only when marks are turned on, so the plain month does not grow. |

## Not observed

- Anything in an iOS simulator or on a device. No iOS runtime is installed, and none was
  downloaded. Every row above comes from Mac Catalyst's UIKit.
- Real taps, drags and scrolling. The rows marked D call the collection view's delegate methods
  directly.
- What the person sees and can do with the wheels when the interval is set: which rows the wheel
  shows, and where it stops.
- The compact style's pop-up and the inline style's month, on screen.
- Whether the year-and-month mode raises with the compact style once the control is in a window.
- How an unavailable day looks, and whether the keyboard skips it.
- The animated forms of the setters.
- `MultiDatePicker` in SwiftUI.
- Screenshots: none were taken, because no simulator was started.
