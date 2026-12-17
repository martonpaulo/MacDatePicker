# Accessibility

What assistive technology reads, and how the control follows the accessibility settings.

## Overview

- **The month.** Each day is a button with its full date, after three navigation buttons. The two
  arrows are named in words, as UIKit names those of `UICalendarView`: Foundation's words for one
  month back and forward, such as «last month» and «next month», with the month they lead to as
  their help. The button between them is named by the month of the selected date or today. A day
  that ``MacDatePickerControl/canSelectDate`` refuses
  reads as unavailable, and a mark's `accessibilityLabel` is read after the date. The selected day
  of an optional date has the Delete action.
- **The field.** Each editable segment is its own adjustable element, in reading order, named with
  the words Foundation has for its unit. The native field is one block, in which a screen reader
  cannot tell the segments apart. The selected element is the segment that
  ``MacDatePickerControl/selectedElement`` reads.
- **The clock.** Its value is the time. It holds the hour and the minute, each an adjustable
  element with its own value, and the half of the day, a button that switches it, as the wheels
  of the iOS time picker. With seconds shown, an adjustable second comes after the minute, as the
  field's seconds segment does; its steps carry into the minute.
- **The disabled state.** A disabled picker reports each day, arrow, segment, stepper and clock
  part as disabled, also when assistive technology read them before the change.
- **The changes.** A stepped segment, a new day and a clock step post a value change, and a new
  month posts a layout change. The month reports the selected days as its selected children.
- **The keyboard.** The month is navigated with the arrow keys, by day and by week, and Full
  Keyboard Access works. The month draws its focus ring whenever it has the focus: on the
  selected day, or on today or the first day of the month when the month shows no selected day.
  Tab and Shift-Tab move through the picker's parts and out of it in both directions, with Full
  Keyboard Access on or off.

The selection follows the system accent colour. Under Increase Contrast a pressed part of the
stepper and the disabled look are stronger, as the system colours are, and the band of a range
gains an outline in the accent colour. A focused field of the text styles has the system's focus
ring around its box, as every native input, and marks its segment in the system's selected content
colour. The control has no material and no animation of its own, so Reduce Motion and Reduce
Transparency have nothing to change. The dynamic type sizes change only the label, as natively: the native picker
keeps its text size. `focused(_:)` and `help(_:)` were not measured against the native control,
which needs a shown window for them.

### How it is checked

`AccessibilityTreeTests` walks from the window down, as assistive technology does, and reads the
roles, labels and values of each style. `AccessibilityActionTests` and `ClockViewTests` perform the
actions and record the notifications. What VoiceOver says on a real screen, and the tree under a
SwiftUI host, have no automated test: the evidence for those is the view code, reviewed in each
change that touches it, and no manual screen-reader pass is run.
