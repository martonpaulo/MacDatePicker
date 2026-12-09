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
- **The clock.** It is one adjustable element: its value is the time, and the increment and
  decrement actions step the active hand.
- **The keyboard.** The month is navigated with the arrow keys, by day and by week, and Full
  Keyboard Access works.

The selection follows the system accent colour. Under Increase Contrast a pressed part of the
stepper and the disabled look are stronger, as the system colours are, and the band of a range
gains an outline in the accent colour. A focused field of the text styles draws no ring around
itself, as the native field: its focus is the marked segment, in the system's selected content
colour. It has
no animation and no material, as the native control, so Reduce Motion and Reduce Transparency have
nothing to change. The dynamic type sizes change only the label, as natively: the native picker
keeps its text size. `focused(_:)` and `help(_:)` were not measured against the native control,
which needs a shown window for them.

### How it is checked

`AccessibilityTreeTests` walks from the window down, as assistive technology does, and reads the
roles, labels and values of each style. What VoiceOver says on a real screen, and the tree under a
SwiftUI host, have no automated test: the evidence for those is the view code, reviewed in each
change that touches it, and no manual screen-reader pass is run.
