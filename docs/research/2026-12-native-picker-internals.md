# How AppKit builds the native date picker

Status: current, observed on macOS 27.2 on 2026-12-08. The selection highlight, the focus ring of the text styles and the pointer are not observed.

Type: research

How `NSDatePicker` is built inside AppKit, and how its text styles behave, where the headers and
[the behaviour study](2026-12-native-picker-behaviour.md) are silent. Nothing here comes from
disassembly: it is names, sizes and behaviour only. No Apple code is copied.

## Contents

- [How each row was observed](#how-each-row-was-observed)
- [The classes](#the-classes)
- [How the control is put together](#how-the-control-is-put-together)
- [Defaults](#defaults)
- [Sizes of the text styles](#sizes-of-the-text-styles)
- [Segments of the text styles](#segments-of-the-text-styles)
- [Sizes of the graphical style](#sizes-of-the-graphical-style)
- [Keys: moving between segments](#keys-moving-between-segments)
- [Keys: stepping a segment](#keys-stepping-a-segment)
- [Keys: typing into a segment](#keys-typing-into-a-segment)
- [Limits, the delegate and the action](#limits-the-delegate-and-the-action)
- [The stepper](#the-stepper)
- [Accessibility tree of the text styles](#accessibility-tree-of-the-text-styles)
- [Environment](#environment)
- [Locales and calendars](#locales-and-calendars)
- [The calendar overlay](#the-calendar-overlay)
- [Not observed](#not-observed)

## How each row was observed

Every probe ran as a `swift` script with the control in a window that was never shown. No pointer
or keyboard event was posted to the system. The scripts are in
`.scratch/prototypes/internals-study/`, which Git ignores.

| Code | Method |
| :--- | :--- |
| R | The Objective-C runtime: class, method, instance variable, property and protocol lists. |
| A | A value read through an accessor: a public property, or a private getter read with key-value coding or a direct call. |
| K | `keyDown(with:)` sent straight to the control, which was the window's first responder. Then the selected segment, the segment strings, `dateValue`, the action count and the delegate count were read. |
| B | A bitmap made with `cacheDisplay(in:to:)`, at 1x or 2x, compared pixel by pixel with another one. |
| X | The accessibility methods of the cell, called in the same process. |

The start is 17 December 2026, 15:30:20 UTC, in the Gregorian calendar and the `en_US` locale,
unless a row says otherwise. Segment positions count every segment, the fixed text too: in
`12/17/2026, 3:30:20 PM` the month is 0, the day 2, the year 4, the hour 6, the minute 8, the
second 10 and AM/PM 12.

## The classes

Found with method R over the AppKit image, for names that hold `DatePicker`.

| Class | Parent | What it is |
| :--- | :--- | :--- |
| `NSDatePicker` | `NSControl` | The control. It holds four instance variables, all for the calendar overlay. Every other value is in the cell. |
| `NSDatePickerCell` | `NSActionCell` | Draws every style, handles every key, tracks the mouse and answers accessibility. |
| `_NSDatePickerCellSubfield` | `NSObject` | One segment of the text styles: `element`, `frame`, `dateFormat`, `stringValue`. |
| `_NSDatePickerFieldElementData` | `NSObject` | The same four values for one segment, with the frame in the control's coordinates. The control's `_fieldElementData` returns the list. |
| `_NSDatePickerCellExtraIvars` | `NSObject` | Graphical style only: the two arrow cells, the «today» button cell, the displayed month, a timer for month changes while an arrow is held, and the disabled text colour. |
| `_NSDatePickerArrowCell` | `NSActionCell` | One month arrow. It repeats while pressed (`getPeriodicDelay:interval:`). |
| `_NSDatePickerRange` | `NSObject` | The range of range mode: a date, a length and the side the anchor is on. It can extend itself to a date and trim itself from the nearest end. |
| `_NSDatePickerCalendarOverlay` | `NSObject` | The calendar overlay: a text picker, a graphical picker, a visual effect view, a panel and a mask path. |
| `_NSDatePickerOverlayPanel` | `NSPanel` | The overlay's window. It can become key, closes when the app resigns active, and passes Tab back to the source view. |

Which class does what, from the method names (R):

| Job | Where |
| :--- | :--- |
| Draws the text styles | `NSDatePickerCell`, `_drawTextFieldWithStepperWithFrame:inView:`. The bezel comes from a private `NSTextFieldCell` (`_fieldBackingCell`). The stepper is a private `NSStepperCell` (`_stepperCell`). |
| Draws the month | `NSDatePickerCell`, `_drawClockAndCalendarWithFrame:inView:`. The whole month is one attributed string (`_calendarContentAttributedStringWithSelectedDayCells:`). The selection is a filled rectangle behind it (`_clockAndCalendarFillDayCell:withColor:inFrame:inView:`). |
| Draws the clock | `NSDatePickerCell`, `_drawAnalogClockWithFrame:inView:`. |
| Tracks the mouse | `NSDatePickerCell`: `trackMouse:inRect:ofView:untilMouseUp:` calls `_textFieldWithStepperTrackMouse:…` or `_clockAndCalendarTrackMouse:…`. The clock hands use `_analogClockTrackAtPoint:inRect:forState:`. The control only forwards `mouseDown`. |
| Finds the segment under a point | `NSDatePickerCell`, `_indexOfSubfieldAtPoint:inTextAreaFrame:`. |
| Finds the day under a point | `NSDatePickerCell`, `_calendarDateComponentsForPoint:inCalendarRect:`. |
| Handles keys | `NSDatePickerCell`, `keyDown:inRect:ofView:`, then `_textFieldWithStepperKeyDown:…` or `_clockAndCalendarKeyDown:…`. |
| Clamps, asks the delegate, sends the action | `NSDatePickerCell`, one method: `_constrainAndSetDateValue:timeInterval:sendActionIfChanged:beepIfNoChange:returnCalendarToHomeMonth:preserveFractionalSeconds:`. |

## How the control is put together

| Observation | How | MacDatePicker should |
| :--- | :--- | :--- |
| The control has no subview and no layer in any style: `subviews` is empty, `wantsLayer` is false and `layer` is `nil`. | A | Not copy this. A view tree is fine; only the result must match. |
| The view is not flipped and not opaque. | A | Nothing. |
| The control has no gesture recognizer and no tracking area while it is in a window that is not shown. | A | Nothing. |
| The cell keeps one selected segment index at all times, 0 at the start. It keeps it when the control is not first responder. | A, K | Keep a selected segment in the model, apart from focus. |
| The cell's flags hold a two-bit count of digits typed and a two-bit «hand being tracked». | R | Model typing as «0, 1 or more digits entered into this segment», and the clock drag as «none, hour, minute, second». |
| Two private switches exist, both off: `_wrapsDateComponentArithmetic` and `_forcesLeadingZeroes`. | A | See the stepping rows. Offer neither as a parameter: they are not public. |
| `needsPanelToBecomeKey` is true and `acceptsFirstResponder` is true while enabled, false while disabled. | A | The text styles take focus only with the keyboard or a click, as a text field does. |

## Defaults

Read from a new `NSDatePicker(frame: .zero)` with method A. They are the same for the three styles.

| Member | Default |
| :--- | :--- |
| `isBezeled` | `true` |
| `isBordered` | `false` |
| `drawsBackground` | `false` |
| `backgroundColor` | `controlBackgroundColor` |
| `textColor` | `controlTextColor` |
| `datePickerElements` | `yearMonthDay` with `hourMinuteSecond` (raw value 238) |
| `datePickerMode` | `single` |
| `presentsCalendarOverlay` | `false` |
| `calendar`, `locale`, `timeZone`, `minDate`, `maxDate` | `nil` |
| `font` | The 13 pt system font, at every control size. Its digits all have one width. |
| `alignment` | `left` (raw value 0). Setting it changes nothing: the text stays at the leading edge. |

MacDatePicker should use the same defaults, and should ignore `alignment` in the text styles.

## Sizes of the text styles

`sizeToFit()` and the accessors, method A. The probe set the system font of each control size
(9, 11, 13, 13 and 13 pt), because the control does not change its font with `controlSize`.

Fitting width in points, regular size, `en_US`, 12-hour time:

| Elements | Text | `textField` | `textFieldAndStepper` |
| :--- | :--- | ---: | ---: |
| `yearMonth` | 12/2026 | 57 | 77 |
| `yearMonthDay` | 12/17/2026 | 77 | 97 |
| `hourMinute` | 3:30 PM | 62 | 82 |
| `hourMinuteSecond` | 3:30:20 PM | 82 | 102 |
| `yearMonthDay`, `hourMinute` | 12/17/2026, 3:30 PM | 140 | 160 |
| `yearMonthDay`, `hourMinuteSecond` | 12/17/2026, 3:30:20 PM | 161 | 181 |

By control size, for `yearMonthDay` with `hourMinute`:

| Value | mini | small | regular | large | extraLarge |
| :--- | ---: | ---: | ---: | ---: | ---: |
| Font the probe set, pt | 9 | 11 | 13 | 13 | 13 |
| `textField` fitting size | 103 x 16 | 122 x 19 | 140 x 21 | 140 x 21 | 140 x 21 |
| `textFieldAndStepper` fitting size | 116 x 16 | 139 x 20 | 160 x 24 | 163 x 28 | 170 x 36 |
| `textFieldAndStepper` intrinsic content size | 114 x 16 | 137 x 18 | 157 x 20 | 160 x 24 | 167 x 32 |
| Alignment insets, stepper style (top, right) | 0, 2 | 2, 2 | 4, 3 | 4, 3 | 4, 3 |
| Text line height | 11 | 14 | 16 | 16 | 16 |
| Stepper cell size | 13 x 16 | 17 x 20 | 20 x 24 | 23 x 28 | 30 x 36 |
| Stepper frame inside the control | 13 x 16 | 17 x 18 | 20 x 20 | 23 x 28 | 30 x 36 |
| First baseline from the top, `textField` | 12 | 14 | 16 | 16 | 16 |
| Last baseline from the bottom, `textField` | 4 | 5 | 5 | 5 | 5 |
| First baseline from the top, stepper style | 12 | 13 | 15 | 15 | 19 |
| Last baseline from the bottom, stepper style | 4 | 5 | 5 | 9 | 13 |

| Observation | How | MacDatePicker should |
| :--- | :--- | :--- |
| The `textField` style has no alignment inset. Its intrinsic content size equals its fitting size. | A | The same. |
| The field is the text plus 2.5 pt on each of the four sides: 16 pt of text gives a 21 pt field. | A (`_textContentRectForTextAreaFrame:inView:`) | Use a 2.5 pt inset as the token for the field's padding. |
| The field keeps its own height in the stepper style: 21 pt at regular size, beside a 24 pt stepper cell. At large and extraLarge the field grows to the stepper's height and the text is centred in it. | A | Size the field and the stepper apart, then centre them on one line. |
| With a bezel, the stepper starts 4 pt after the field. Without a bezel the gap is 0 and the fitting size stays the same. | A | Use 4 pt as the gap token. |
| With the font never set, `controlSize` changes only the stepper: the `textField` style fits 143 x 21 at every size. | A | Take the text size from the font, and take only the stepper from the control size. SwiftUI's `controlSize` then needs the font set too, as SwiftUI does for the native control. |
| A larger font makes the field larger: 20 pt gives a 24 pt line and a 202 x 29 field. The graphical style ignores the font. | A | The same. |
| The fitting size does not change with the date: 1/1/2026 fits the same 140 pt as 12/28/2026. | A | Give each segment a fixed width. See the next section. |
| In a frame larger than the fitting size, the text stays 2.5 pt from the left and bottom edges. | A | Pin the text to the leading edge. Centre it vertically: the bottom pin is a side effect of the cell. |
| `focusRingMaskBounds` is an empty rectangle for the text styles, also as first responder. For the graphical style it is the month's rectangle, 138.5 x 148, and never the clock. | A, in a window that is not key | Draw the focus ring around the month only. The text styles are not settled: see [Not observed](#not-observed). |

## Segments of the text styles

The cell's `_subfields` list, method A.

| Observation | How | MacDatePicker should |
| :--- | :--- | :--- |
| The field is a list of segments. An editable segment has an element code and a date format of its own (`M`, `d`, `y`, `h`, `mm`, `ss`, `a`). A fixed segment has the code 100 and a string (`/`, `, `, `:`, a space). | A | Build the same list from the locale's date format: one model, used by drawing, keys, hit testing and accessibility. |
| Element codes: 0 second, 1 minute, 2 hour, 3 AM/PM, 5 day, 6 month, 7 year, 8 era, 9 flexible day period (`B`). | A | Use an enumeration with the same cases. |
| The `era` and `timeZone` element flags add no segment and change no size, in the Gregorian calendar. | A | Accept the flags and show nothing for them, as the native control does. |
| Each editable segment has a fixed width: the widest value it can show. At 13 pt: month 14.07, day 16.19, year 33.16, hour 14.07, minute and second 16.58, AM/PM 19.97. | A | Measure the widest value of each segment once per font and locale, and cache it. |
| The segments are laid side by side with no gap. The text area is their total width plus 5 pt. | A | The same. |
| A point picks a segment by its frame, fixed segments too. Above or below the 16 pt text line it picks nothing. | A (`_indexOfSubfieldAtPoint:inTextAreaFrame:`) | Hit test by segment frame. What a click on a fixed segment then selects was not observed. |
| The date format is the locale's short date and time format, taken apart. The private method that builds it is named as a hack by its own author. | R, A | Take the pattern from `DateFormatter` with the short styles, and split it into segments. |
| `_forcesLeadingZeroes`, when set, changes `M`, `d` and `h` to `MM`, `dd` and `hh`, and the field grows from 181 to 185 pt. | A | Not offer it. |

## Sizes of the graphical style

| Observation | How | MacDatePicker should |
| :--- | :--- | :--- |
| Fitting sizes: month 139 x 148, clock 122 x 123, both 277 x 148. They are the same at every control size, font, locale and calendar. | A | Already recorded as the native size. The package is larger on purpose. |
| With both, the clock's frame starts 16 pt after the month and is centred vertically. | A (`_clockAndCalendarGetClockFrame:…`) | Use it as the native gap when comparing. |
| The clock alone has alignment insets: left 1, bottom 4, right 2. Its intrinsic content size is 119 x 119. | A | Nothing. |
| The month is one attributed string. The title is 13 pt bold in `labelColor`. The weekday row is 10 pt bold in `secondaryLabelColor`. The days are 10 pt regular in `labelColor`. Days of the months before and after are `tertiaryLabelColor`. | A | Use the same four system colours for the same four roles. |
| The columns are centre tab stops 18.5 pt apart, the first at 17.5 pt. Every line is at least 18 pt high, the title line 17 pt. | A (the string's paragraph styles) | Native pitch: 18.5 pt by 18 pt. |
| The string always holds six weeks. | A | Keep six rows, so the height never changes. |
| A day is 18.5 pt wide and 18 pt high for the hit test. The grid starts 4.5 pt from the left edge and 3 pt from the bottom. A point on a day of another month gives no date. | A (`_calendarDateComponentsForPoint:inCalendarRect:`) | Hit areas touch each other, with no dead space between days. |
| The selected day's mark is 19 pt wide and 16 pt high: the column's full width, and 2 pt less than the row. | B at 2x: three bitmaps with three selected days, keeping the pixels that differ from both others | Nothing: the package draws a circle. |
| The arrows are 6 x 7 pt and the «today» dot is 7 x 7 pt, in the top right corner, about 14 pt apart. | A | Nothing: far below a comfortable click size. The package's are larger. |
| The clock face is 120 pt across, centred 61 pt from the top and left of its 122 x 123 frame. | B at 2x: the bounds of the pixels with any ink | Native radius: 60 pt. |

## Keys: moving between segments

All with method K.

| Key | Result | MacDatePicker should |
| :--- | :--- | :--- |
| Right | Selects the next editable segment. From the last it goes to the first. | Follow. |
| Left | Selects the segment before. From the first it goes to the last. | Follow. |
| Tab | Selects the next editable segment. On the last, the cell does not handle it and the key goes to the next responder, so focus leaves the control. | Follow. |
| Shift with Tab | Selects the segment before. On the first, the key goes to the next responder. | Follow. |
| `/`, `-`, `.`, `,`, `:` and Space | Each selects the next segment, whatever the locale's own separator is. On the last segment nothing happens. | Follow: any of these six moves on. |
| Return | Makes a pending digit final. With no pending digit the key is passed to the next responder, so a default button still works. | Follow. |
| Escape | Passed to the next responder. A pending digit is not cancelled: it becomes final when its timer ends. | Follow the pass. Cancelling the pending digit would be better, and differs. |
| Home, End, Page Up, Page Down, any other letter | Nothing changes. The key is passed to the next responder. | Follow. |
| Shift, Option or Command with an arrow | The same as the arrow alone. | Follow. |
| Focus arrives, by the key loop forward or backward, or by code | The selected segment is the one selected before. It is the first only the first time. | Follow: do not reset the selection on focus. |

## Keys: stepping a segment

All with method K. Each step sends the action once and asks the delegate once.

| Key | Result | MacDatePicker should |
| :--- | :--- | :--- |
| Up on the month, at 12 | 1/17/2027: the year goes up. The step does not wrap inside the segment. | Follow. |
| Up on the day, at 31 December | 1/1/2027: the month and the year go up. | Follow. |
| Up on the day, at 28 February 2027 | 3/1/2027. | Follow. |
| Up on the month, at 31 January | 2/28/2027: the day is clamped to the month's length. A second Up gives 3/28: the 31 is not remembered. | Follow. |
| Up on the year, at 29 February 2028 | 2/28/2029. Down then gives 2/28/2028. | Follow. |
| Up on the hour, at 11 AM | 12 PM. At 11 PM it gives 12 AM of the next day. | Follow. |
| Up on the minute, at 23:59 | 00:00 of the next day. The second does the same at 59. | Follow. |
| Up or Down on AM/PM | Changes between AM and PM on the same day. It never changes the day. | Follow. |
| Up on the minute, seconds not shown | The hidden seconds stay: 15:30:20 becomes 15:31:20. | Follow: never clear a part that is not shown. |
| Up on the month, in the `yearMonth` elements | The hidden day is kept and clamped: 31 January becomes 28 February. | Follow. |
| Up in a time-only field, at 23:59 | The hidden date goes to the next day. | Follow. |
| Up or Down in range mode | The start date steps. `timeInterval` stays. The field never shows the range. | Follow. |
| Any step with `_wrapsDateComponentArithmetic` set | The segment wraps and nothing else changes: month 12 gives 1 in the same year, day 31 gives 1 in the same month, minute 59 gives 0 in the same hour. | Know that both behaviours exist. The default, the one to follow, carries over. |

## Keys: typing into a segment

All with method K. «Pending» means the segment shows the digit and `dateValue` has not changed.

| Typed | Result | MacDatePicker should |
| :--- | :--- | :--- |
| A digit that can start a larger value: `1` in the month, `3` in the day, `1` in a 12-hour hour | Pending. No action yet. | Follow. |
| A digit that cannot: `2` in the month, `5` in the day, `2` in a 12-hour hour | Final at once, with one action. The selection does not move to the next segment. | Follow: no automatic move. |
| The second digit: `1` then `1` | Final: month 11, one action. | Follow. |
| A second digit that makes no valid value: `1` then `3` in the month | The `3` is dropped. The `1` stays pending. | Follow. |
| `3` in the day in February | Final at once: no day from 30 to 39 exists in that month. | Follow: «can start a larger value» depends on the month shown. |
| A third digit, straight after two | Dropped. The segment takes no digit until about 1 second passes or the selection moves away and back. | Follow: after a complete value, wait for the timer or a move. |
| A pending digit, then nothing | Final after between 0.5 and 1 second, with one action. | Follow, with a 1 second timer. |
| A pending digit, then Right, Left, Tab or Return | Final at once, then the key does its own work. | Follow. |
| A pending digit, then Up | The digit becomes final, then the step runs: two actions. | Follow. |
| A pending digit, then focus leaves | Final, with one action. | Follow. |
| `0` in a 12-hour hour | Pending, shown as `0`. After the timer the old value comes back, with no action. | Follow, and treat `0` in the month and the day the same way. |
| The year: `2`, `0`, `2`, `7` | Each digit is pending and replaces the text from the left: `2`, `20`, `202`. The fourth makes it final. A fifth digit is dropped. | Follow. |
| The year: one or two digits, then leave | The year is taken as typed: `5` gives the year 5, `99` the year 99. No century is added. | Follow, although it is easy to get wrong. A century guess is not native. |
| The year: `0`, then leave | The old year comes back. | Follow. |
| Delete, on a segment with no typing in progress | Removes the last character of the text: `17` becomes `1`, then empty. `dateValue` does not change. | Follow. |
| Delete to empty, then leave | The old value comes back, with no action. The delegate is asked once. | Follow. |
| Delete, straight after a complete value | Nothing, until the timer ends. | Follow. |
| Forward Delete | Nothing. | Follow. |
| `a` or `p`, capital too, on the AM/PM segment | Sets AM or PM. Typing the one already set does nothing and sends no action. | Follow. |
| `a` or `p` on any other segment, when the field shows a time | The same: AM or PM is set. With Command held too. | Follow, without the Command case. |
| `a` or `p` in a 24-hour field | The hour moves by 12: 19 becomes 07 with `a`. | Differ: ignore the letters when no AM/PM segment is shown. |
| `a` or `p` when the field shows no time | Nothing. | Follow. |
| A digit or Delete on the AM/PM segment | Nothing. The key is consumed. | Follow. |
| 24-hour hour: `2` then `3` | 23. `2` then `5`: the `5` is dropped and `2` becomes 02 after the timer. `0` alone becomes 00 after the timer. | Follow. |
| A digit in the locale's own digits (Arabic-Indic `٢`) or a Latin digit, in `ar_SA` | Both are taken. | Accept both: map the locale's digits to 0 through 9 with a number formatter. |

## Limits, the delegate and the action

All with method K, with `minDate` 10 December and `maxDate` 20 December 2026, 15:30:20.

| Observation | MacDatePicker should |
| :--- | :--- |
| Up on the day at the maximum changes nothing and sends no action. The delegate is still asked. | Follow. |
| Up on the month, which would give 17 January, gives 20 December: the result is clamped to the maximum, with one action. Down then gives 10 December. | Follow: clamp, do not refuse. |
| Typing a day above the maximum (`25`) gives the 20th. Typing one below the minimum (`5`) gives the 10th. | Follow. |
| Typing a month that the limits clamp back to the same date shows no change and sends no action. | Follow. |
| Setting `dateValue` in code beyond the maximum stores the maximum. | Follow. |
| Setting `minDate`, `maxDate` or `dateValue` in code asks the delegate too. | Differ only if this causes trouble: Apple documents the delegate for changes the person attempts. |
| A delegate that replaces the proposed date wins: the field shows the delegate's date. | Follow. |
| The action is sent only when `dateValue` changed. | Follow. |

## The stepper

| Observation | How | MacDatePicker should |
| :--- | :--- | :--- |
| The stepper cell runs from 0 to 1 in steps of 0.1, wraps, repeats while held, and rests at 0.5. Its target is the date picker cell. | A | Treat the stepper as two buttons, not as a number. |
| After each change the cell steps the selected segment up or down once and puts the stepper back to 0.5. | A: the value set and the cell's action called | Follow. |
| The result is the same as the Up or Down key on that segment: the same carry, clamp, action and delegate call. | A (`_incrementSelectedSubfield`, `_decrementSelectedSubfield`) | Use one function for the key and the stepper. |
| With no focus, the stepper steps the segment that the cell has selected: the first one at the start. | A, with the control not first responder | Follow: the stepper always works. Whether a click on it also takes focus was not observed. |
| The stepper is not drawn in the `textField` style, and the keys work the same there. | K | Follow. |

## Accessibility tree of the text styles

Method X. The control itself is not an accessibility element; its one child is the cell.

| Element | Attributes | Actions |
| :--- | :--- | :--- |
| The cell | Role `AXDateTimeArea`, role description «date time area». `AXValue` is the date and can be set. `AXMinValue` and `AXMaxValue` are the limits. `AXDateTimeComponents` is the element flags' raw value. No title and no description. | `AXIncrement` and `AXDecrement`: one step of the selected segment. |
| The stepper, child of the cell, stepper style only | Role `AXIncrementor`, role description «stepper». Value 0.5, minimum 0, maximum 1. | `AXIncrement`, `AXDecrement`: one step of the selected segment. |
| Two arrow buttons, children of the stepper | Role `AXButton`, subroles `AXIncrementArrow` and `AXDecrementArrow`. | `AXPress`. |

| Observation | MacDatePicker should |
| :--- | :--- |
| The segments are not elements. A screen reader user cannot tell which segment is selected, or select another one, through this tree. | Differ on purpose: expose each editable segment as an adjustable child with a label from Foundation («month», «day») and its value, inside one date field element whose value is the full date. |
| The cell's value is a date object, not text. | Give the container the date as its value and a formatted string as its value description. |
| The `textField` style has no child. | With segments as children, both styles have the same tree, and the stepper style adds the stepper. |

## Environment

Methods A and B, on `yearMonthDay` with `hourMinute` at regular size.

| Change | What happens | MacDatePicker should |
| :--- | :--- | :--- |
| `isEnabled = false` | No size changes. The text is drawn in `disabledControlTextColor` (25 % alpha, against 85 % when enabled). The stepper is drawn disabled. `acceptsFirstResponder` becomes false. | Follow. |
| `textColor` set, enabled | The segments and the fixed text take the colour. | Follow. |
| `textColor` set, disabled | The custom colour is ignored: the same pixels as a disabled picker with no custom colour. | Follow. |
| `isBezeled = false` | The bezel and the field's fill go. `isBordered` reads false too. No size and no text position changes. The stepper moves 4 pt toward the field. | Follow: the text does not move when the bezel goes. |
| `isBordered = false` | The same as `isBezeled = false`: both read false after. | Follow: one switch for the frame. |
| `isBezeled = false`, then `isBordered = true` | A one-pixel line around the field, black at 25 % alpha, with no fill. | Follow. |
| `isBordered = true` with the bezel, or `isBezeled = true` with the border | The other switch reads false after: the two never read true together ([#20](https://github.com/martonpaulo/MacDatePicker/issues/20)). | Follow: one frame at a time. |
| `drawsBackground` or `backgroundColor`, with the bezel | Nothing changes: the bitmaps are identical. | Follow: the bezel owns the fill. |
| `drawsBackground = true`, without the bezel | The whole frame is filled with `backgroundColor`, to the corners. A border is drawn over it. | Follow. |
| Dark appearance | No size changes. Field fill and text change with the system colours. | Use system colours only; nothing else to do. |
| `controlSize` | Changes the stepper and, through it, the height. The font follows only if the app sets it. | See [Sizes of the text styles](#sizes-of-the-text-styles). |
| `userInterfaceLayoutDirection = .rightToLeft`, locale `en_US` | Nothing moves: the stepper stays on the right and the segments keep their order. | Differ with care. SwiftUI's `layoutDirection` normally follows the locale, so both agree in practice. |
| A right-to-left locale (`he_IL`, `ar_SA`), any layout direction | The stepper is on the left, 4 pt before the field. The alignment insets move to the left side. | Take the side from the locale's direction, as the native control does. |
| The graphical style, a right-to-left locale (`ar`) or `userInterfaceLayoutDirection = .rightToLeft`, in AppKit and under SwiftUI's `layoutDirection` | The locale alone mirrors the month: the days run from the right, the title is at the right and the arrows at the left. A layout direction changes no pixel, with `en_US` and with `ar`. The month stays at the left of the clock in every case. SwiftUI leaves the direction of its `NSDatePicker` as left-to-right ([#22](https://github.com/martonpaulo/MacDatePicker/issues/22)). | Follow: the order comes from the locale, and the month stays at the left. |
| A locale with 24-hour time (`de_DE`, `en_GB`, `fr_FR`, `ja_JP`, `pt_BR`) | The hour's format is `HH` or `H`, the AM/PM segment and its space go, and the field is about 20 pt narrower (180 to 161 pt in `de_DE` with seconds). | Build the segments from the format; never assume AM/PM. |
| The system setting that forces 12-hour time | Every locale shows `h` and AM/PM, the 24-hour ones too. | Follow it for free by using `DateFormatter`, which reads the setting. |

## Locales and calendars

Method A for the segments, method K for the keys. Stepper style, `yearMonthDay`, 13 pt. The rows
«with time» add `hourMinuteSecond` and were read while the system setting forced 12-hour time.

| Case | Segments, left to right as drawn | Fitting width | MacDatePicker should |
| :--- | :--- | ---: | :--- |
| Gregorian, `en_US` | `M` / `d` / `y` | 97 | Baseline. |
| Gregorian, `de_DE`, with time | `d` . `M` . `y`, then the time | 180 | Order and separators from the locale. |
| Gregorian, `ja_JP`, with time | `y` / `M` / `d`, then `a` before the hour, and the hour as `K` | 181 | AM/PM can come before the hour. |
| Gregorian, `hi_IN` and `zh_CN`, with time | The day period is element 9, format `B` («in the afternoon»), not AM/PM | 186, 181 | Support a flexible day period segment. |
| Gregorian, `ko_KR` | `y` «. » `M` «. » `d` «. » | 192 with time | Separators can be two characters and can end the field. |
| Gregorian, `he_IL` and `ar_SA`, with time | The list is in visual order: AM/PM, hour, minute, second, then the date | 182, 158 | Keep the list in visual order for hit testing and drawing. |
| Japanese, `ja_JP` | An era segment (`GGGGG`, shown as `R`) then `y` / `MM` / `dd` | 109 | Show the era when the calendar needs it, whatever the `era` flag says. |
| Japanese, `en_US` | `M` / `d` / era, `y` | 106 | The same. |
| Hebrew, `en_US` | `d`, `MMM` (the month's name), `y`: 7 Tevet 5787 | 121 | A month segment can be a name. |
| Hebrew, `he_IL` | `y`, `MMMM`, `d` in Hebrew letters | 143 | Numbers can be letters. Take every string from the formatter. |
| Persian, `fa_IR` | `y` / `M` / `d` in Persian digits | 87 | Digits come from the locale. |
| Persian, `en_US` | `M` / `d` / `y`, then an era segment `G` («AP») | 117 | An era can follow the year. |
| Buddhist, `th_TH` | `d` / `M` / `y` (2569) | 97 | Nothing special. |
| Islamic Umm al-Qura, `ar_SA` | Era, `y`, `MMM`, `d` | 163 | Era and month name together. |
| Chinese, `zh_CN` | `MMM` and `ddd` only: no year segment | 77 | A calendar can give a field with no year. |

| Observation | How | MacDatePicker should |
| :--- | :--- | :--- |
| The graphical style is 139 x 148 in every one of these calendars. | A | Nothing. |
| In `he_IL` and `ar_SA`, Right selects the segment on the right and Left the one on the left: the arrows follow the picture, not the reading order. Tab moves the same way as Right. | K | Follow for the arrows. For Tab, reading order would be better; decide when right-to-left is built. |
| In a right-to-left locale the first selected segment is the leftmost one, which is AM/PM. | K | Differ: start on the first segment in reading order. |
| Hebrew: Up on the month passes through the leap month, Adar I then Adar II, and into the next year after Elul. | K | Step months with `Calendar`, never with a number from 1 to 12. |
| Japanese: Down on the year passes from Reiwa 1 to Heisei 30. The era segment changes by itself. | K | The same: step with `Calendar`. |
| Japanese: Up or Down on the era segment changes the era and keeps the year's number: Heisei 5 becomes Reiwa 5. | K | Follow. |
| Japanese: a digit typed on the era segment replaces the era's text with the digit until the segment redraws. | K | Differ: ignore digits on the era. It looks like a defect. |
| `ja_JP`: `a` and `p` do nothing. | K | Follow: the letters work only when the locale's AM and PM symbols start with them. |

## The calendar overlay

Structure from method R, support from method A. The overlay was never opened: it would show a
window on the screen.

| Observation | How | MacDatePicker should |
| :--- | :--- | :--- |
| The overlay is supported in both text styles with any elements, and never in the graphical style. | A (`_currentConfigurationSupportsCalendarOverlay`) | The same. |
| It opens only for the day, month and year segments, never for a time segment. | A (`_shouldShowOverlayForElement:` for each element code) | Open the popover when a date segment is selected, and close it when a time segment is. |
| It holds two pickers: a text one and a graphical one. The control's own `_isInOverlay` marks a picker that lives inside an overlay. | R | The popover can hold the month view alone: the field stays visible under it. |
| It is a panel with a visual effect view and a mask path, placed from the frame of the source's segments, with forms for right-to-left and for opening upward. | R (method names) | Use a native popover, as the product definition says. |
| Tab and Shift with Tab in the overlay close it and move focus in the source window. | R (`_selectNextKeyViewHidingOverlayView:`) | The same from the popover. |
| The overlay takes `minDate` and `maxDate` from the source. | R (the `…minDate:maxDate:` form of the show method) | The same. |

## Not observed

- The selection highlight of a segment: its colour, shape and inset. The control does not draw it
  in a window that is not key, and no window was made key.
- The focus ring of the text styles, for the same reason. The mask bounds read empty.
- Every pointer action in the text styles: which segment a click on a fixed segment selects,
  whether a click on the stepper takes focus, and how fast a held stepper repeats.
- How a flexible day period segment (`B`) steps and what typing does in it.
- The beep. A method name says a rejected change can beep; no sound was captured.
- Whether the text inside a segment is aligned left, right or centre when it is narrower than the
  segment.
- The overlay on screen: its size, its position and when it closes.
- The keys while the control is disabled. A disabled control refuses focus, so no key reaches it;
  the direct call used here goes around that and proves nothing.
- Increase Contrast, Reduce Transparency and the accent colour: they need system settings, which
  were not changed.
- Calendars other than the nine listed, and time zones other than UTC.
