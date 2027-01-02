# ``MacDatePicker``

A date and time picker for macOS with the parameters and behaviour of the native control, and a
month grid in the look of the iOS calendar.

## Overview

MacDatePicker replaces `NSDatePicker` in AppKit and `DatePicker` in SwiftUI. Change the type name
and keep the same arguments: ``MacDatePickerControl`` has every property of `NSDatePicker`, and
``MacDatePicker/MacDatePicker`` has every initializer of `DatePicker`.

With no extension turned on, the control behaves as the native one. Each capability that the native
macOS control lacks is an added parameter with a default that turns it off, except two: the month
and year jump of the calendar's title, and Copy, Paste and Cut, which change nothing until the
person uses them.

Every word the control shows comes from a Foundation formatter, in the person's locale and
calendar. The package has no dependency and bundles no image, font or other resource.

## Topics

### Essentials

- <doc:GettingStarted>
- <doc:ReplacingTheNativeDatePicker>
- ``MacDatePickerControl``
- ``MacDatePicker/MacDatePicker``

### The styles

- <doc:Styles>
- ``MacDatePickerStyle``
- ``MacDatePickerStyleConfiguration``
- ``MacDefaultDatePickerStyle``
- ``MacFieldDatePickerStyle``
- ``MacStepperFieldDatePickerStyle``
- ``MacCompactDatePickerStyle``
- ``MacGraphicalDatePickerStyle``

### The text styles

- <doc:FieldFormat>
- <doc:CopyAndPaste>
- <doc:Undo>
- <doc:SelectedElement>
- <doc:Seconds>
- <doc:DurationField>
- ``MacDatePickerFieldFormat``
- ``MacDatePickerElement``

### Selections

- <doc:SelectionKinds>
- ``MacDatePickerSelectionKind``
- ``MacMultiDatePicker``

### The month and the clock

- <doc:MarksAndUnavailableDays>
- <doc:MinuteInterval>
- <doc:MonthYearJump>
- ``MacDatePickerMark``

### SwiftUI

- <doc:LookInSwiftUI>

### AppKit

- <doc:CocoaBindings>
- ``MacDatePickerDelegate``

### Region and accessibility

- <doc:TimeZones>
- <doc:RightToLeftAndCalendars>
- <doc:Accessibility>
