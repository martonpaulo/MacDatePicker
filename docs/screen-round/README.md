# Real-screen round

Type: reference

The captures of the real-screen round of [#14](https://github.com/martonpaulo/MacDatePicker/issues/14), taken on 2026-12-08 on macOS 27.2 at 2x, from the demo app (`make demo`) of commit `7a2a05c`.

## Contents

- [Where the captures are](#where-the-captures-are)
- [How the captures were made](#how-the-captures-were-made)
- [Results](#results)
- [Differences from the native control](#differences-from-the-native-control)
- [Steps left for the owner](#steps-left-for-the-owner)

## Where the captures are

No capture is in the tree: a picture in Git weighs on every app that adds the package
([#152](https://github.com/martonpaulo/MacDatePicker/issues/152)).

- The pictures this page names are regions of a real screen, so no workflow makes them again. Git's
  history keeps them: each name in the Capture column is a file of
  [`docs/screen-round/` at commit `fcb08c9`](https://github.com/martonpaulo/MacDatePicker/tree/fcb08c90c808fbfceda50ca5b153a63647bb0a77/docs/screen-round),
  the last commit that holds them.
- The drawings of every section of the demo app, the native control beside MacDatePicker, are in
  the `captures` artifact of each run of the
  [Measure workflow](https://github.com/martonpaulo/MacDatePicker/actions/workflows/measure.yml),
  kept for 7 days. They are drawn with no window on screen, in each appearance, locale and
  direction, and a run started by hand draws them again.
- A new real-screen capture goes to the issue it is evidence for, as an attachment, and its row
  here cites that issue.

## How the captures were made

- An agent drove the demo with synthetic clicks and keys (`CGEvent`) and read positions from the accessibility tree.
- Each picture is a region of the screen inside the demo window (`screencapture -R`), so it shows the demo and its own menus and overlays only. `01` and `11a` are captures of one window.
- The system appearance was dark. The demo was set to light by its Debug menu, and a native overlay or menu still follows the system, so it is dark in some pictures.
- A negative result from synthetic input is «inconclusive», never «failed».
- Step 38 was added on 2026-12-09 from commit `2955032`, on macOS 27.2.1 at 2x: one key window of an active app holds the native field above MacDatePicker's, each focused in turn, light appearance. Each picture is a region of the screen (`screencapture -R`). In both, the most frequent colour of the mark is the same, red 41 to 42, green 98, blue 217 of 255.
- Step 37 was completed on 2026-12-09 from commit `6dbce3a`, on macOS 27.2.1 ([#31](https://github.com/martonpaulo/MacDatePicker/issues/31)): one key window of an active app holds one `DatePicker` or one `MacDatePicker` made by SwiftUI in one style, over a plain grey backdrop. A click sent to the window inside the process lands on the day, then, in another run, on the hour, and the windows of the app are counted: the day opens one overlay panel in each of the three styles of both controls, and the hour opens none. `37e` and `37f` are regions of the screen with the automatic style.
- «Same» and «different» compare MacDatePicker with the native control in the same picture. «Shown» is a step with no native side.

## Results

| Step | Capture | Native | MacDatePicker | Result |
| :--- | :--- | :--- | :--- | :--- |
| 1 | `01-styles-light.png` | Section Styles, light | Section Styles, light | shown |
| 2 | `02a-native-appkit-day-selected.png`, `02b-macdatepicker-appkit-day-selected.png` | The day is marked, with no focus ring around the field | The day is marked, with a focus ring around the field | different |
| 3 | `03a-pointer-over-native-field.png`, `03b-pointer-over-macdatepicker-field.png` | Arrow pointer | Arrow pointer | same |
| 4 | `04a` to `04d` (`-compact-overlay-…`) | The overlay covers the field and holds the field, a stepper and a small month | A popover under the field holds the month grid | different, by design |
| 5 | `05a-escape-from-field.png`, `05b-day-clicked-in-calendar.png`, `05c-escape-from-calendar.png`, `05d-right-arrow-in-calendar.png` | Not driven | The overlay stayed open after Escape, twice. A right arrow sent the same way moved the day, so keys arrived. The first click on a day gave the day the focus and did not change the date | inconclusive |
| 6 | `06-custom-style.png` | The app's own style around the native month | The app's own style around the month grid | same |
| 7 | `07a-empty-value-overlay-appkit.png`, `07b-empty-value-overlay-swiftui.png` | No such setting | SwiftUI: the overlay opens on the month of today with no day marked. AppKit: a click in the empty field opened no overlay | SwiftUI shown; AppKit not shown (the click may have missed a part of the empty field) |
| 8 | `08a-month-year-menu-appkit.png`, `08b-month-year-menu-swiftui.png` | No such setting | The menu of months and the year submenu open from the title | shown |
| 9 | `09-field-formats.png` | No such setting | The four formats | shown; the 24-hour part is the owner's |
| 10 | `10a-seconds-swiftui.png`, `10b-seconds-up-arrow.png` | No such setting in SwiftUI | The seconds part is marked and the up arrow gives 21 | shown |
| 11 | `11a-edit-menu-open.png`, `11b-after-paste.png` | — | Copy and Paste are enabled, Cut and Select All are not. The pasted text holds the same day, so the field reads the same | shown |
| 12 | `12-context-menu.png` | — | Copy and Paste | shown |
| 14 | `14a-selected-element-appkit.png`, `14b-selected-element-swiftui.png` | No such setting | AppKit: the day is marked with the focus ring. SwiftUI: the label reads «Day» and the calendar overlay opens, so the field marks nothing | shown |
| 16 | `16-tint.png` | The SwiftUI tint does not colour the native month | The tint colours the selected day and today. The focus ring keeps the accent colour | different, by design |
| 17 | `17a` to `17h` (`-table-…`, `-row-selected-…`) | A click on the field selects the row and marks the day | The same. In the SwiftUI table the click also opens the overlay, and the label «Second row» takes two lines, as the field is wider | different (size) |
| 18 | `18a-menu-item-macdatepicker-open.png`, `18b-menu-item-macdatepicker-keys.png`, `18c-menu-item-native-keys.png` | The field takes the keys and marks the part. The up arrow also moves the menu's highlight | The same | same |
| 19 | `19a` to `19f` (`-dark-…`) | Dark | Dark | shown |
| 20 | `20b-styles-pt-BR.png`, `20c-styles-ar.png`, `20d-styles-ja.png`, `20e-styles-en-right-to-left.png` (`en_US` is `01`) | — | `ar`: the comma stands beside the time, not beside the date. `ja`: the field is wider, with empty space before the era | different |
| 21 | `21a-hours.png`, `21b-minutes.png`, `21c-seconds.png` | No such setting | One part marked at a time, no AM/PM part | shown |
| 22 | `22a-separator.png`, `22b-empty-space.png` | No such setting | Both clicks mark the hours | shown |
| 23 | `23-pointer.png` | No such setting | Arrow pointer | shown |
| 24 | `24a-first-digit.png`, `24b-second-digit.png` | No such setting | ` 4`, then `45` | shown |
| 25 | `25-seventy-five.png` | No such setting | After `7` and `5` the minutes read `45`. The keys came inside the typing delay after the full `45` of step 24, which takes no digit. Typed after it, `7` gives `07` and `5` is dropped, as the native field does ([#39](https://github.com/martonpaulo/MacDatePicker/issues/39)) | inconclusive |
| 26 | `26-ninety-nine.png` | No such setting | After `99` the hours read `9`, and the value is `9:45:03`: the second `9` makes no hour and is dropped, as the native field does. The step's `23` was a wrong expectation ([#39](https://github.com/martonpaulo/MacDatePicker/issues/39)) | as documented |
| 27 | `27a-tab.png`, `27b-arrows.png` | No such setting | Tab moves from the hours to the minutes; Shift-Tab and two right arrows end on the seconds | shown |
| 28 | `28a-at-0-00-59.png`, `28b-up-carries.png`, `28c-down-borrows.png` | No such setting | `0:00:59`, up gives `0:01:00`, down gives `0:00:59` | shown |
| 29 | `29a-upper-arrow-pressed.png`, `29b-lower-arrow-pressed.png` | No such setting | One second for each click, and the pressed arrow is darker | shown |
| 30 | `30a-held-up-end.png`, `30b-held-down-end.png` | No such setting | Held from `23:59:50` it stops at `23:59:59`; held from `0:00:05` it stops at `0:00:00` | shown |
| 31 | `31-stepper-no-part-marked.png` | No such setting | The stepper steps the hours: `2:02:03` | shown |
| 32 | `32a-duration-right-to-left.png`, `32b-duration-ar.png` | No such setting | With `ar` the stepper is on the left. With `en_US` and Right to Left it stays on the right, as the native stepper of the date field does in `20e` | shown |
| 33 | `33-after-paste.png` | No such setting | Copy gives `1:02:03`; a paste of `0:10:00` gives `0:10:00` | shown |
| 37 | `37a-native-swiftui-field.png`, `37b-native-swiftui-field-stepper.png`, `37c-macdatepicker-swiftui-field.png`, `37d-macdatepicker-swiftui-field-stepper.png`, `37e-native-swiftui-automatic.png`, `37f-macdatepicker-swiftui-automatic.png` | A click on the day opens the overlay in the `field`, `stepperField` and automatic styles; a click on the hour opens none | The same in the three styles | same |
| 38 | `38a-native-field-focused.png`, `38b-macdatepicker-field-focused.png` | The month is marked, with no focus ring around the field | The same: no focus ring, and the mark has the colour and the place of the native one | same |

## Differences from the native control

Each has its own issue; the issue numbers are in the comment on [#14](https://github.com/martonpaulo/MacDatePicker/issues/14).

- The focus ring around a focused field, where the native field shows none (`02a`, `02b`). Fixed since: step 38 shows the two fields focused, the same ([#37](https://github.com/martonpaulo/MacDatePicker/issues/37)).
- The look of the stepper: the native one has dark arrows on a grey ground, MacDatePicker's has pale arrows in an outline (`02a`, `17a`).
- The size of the field with its stepper: 165 x 26 points against 162 x 22 in AppKit, and 163 x 24 against 160 x 20 in SwiftUI, read from the accessibility tree (`17h`).
- In `ar`, the place of the comma between the date and the time (`20c`).
- In the Japanese calendar, the width of the field and the space around the era (`20d`).
- A closed calendar overlay leaves its windows in the on-screen window list; the native overlay leaves none.

Known and decided elsewhere: the AM/PM word of the analogue clock in 24-hour time ([#36](https://github.com/martonpaulo/MacDatePicker/issues/36)).

## Steps left for the owner

- 9: the 12-hour field with the system's 24-hour setting on.
- 13: the alert sound after a paste of «not a date».
- 15 and 34 to 36: VoiceOver.
- 38: the Styles section in `ja` and `pt_BR` with the 24-hour setting on.
- 5, again by hand: Escape with the overlay open, from the field and from the calendar.
