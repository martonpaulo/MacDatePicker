# Accessibility

What assistive technology reads, and how the control follows the accessibility settings.

## Overview

- **The month.** Each day is a button with its full date, after three navigation buttons whose words
  come from the system's own strings. A day that ``MacDatePickerControl/canSelectDate`` refuses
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

The selection follows the system accent colour, and the control follows Increase Contrast and
Reduce Motion.

### How it is checked

No automated test of assistive technology exists yet. The evidence is the view code, reviewed in
each change that touches it, and no manual screen-reader pass is run.
