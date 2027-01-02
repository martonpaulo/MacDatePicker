# Changelog

All notable changes to MacDatePicker are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the versions follow
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Changed

- The package is built, tested and measured with Xcode 26.6 and Swift 6.3.3 everywhere, and its size
  limit is 800 KiB, since Xcode 26.6 makes the same code larger than Xcode 27.2 did
  ([martonpaulo/workbench#3649](https://github.com/martonpaulo/workbench/issues/3649)).

### Fixed

- In a window that aligns its text to the trailing edge, the stepper stays beside the field, as in
  the native number field with arrows. Before, it moved inside the field, as in a grouped form
  ([#193](https://github.com/martonpaulo/MacDatePicker/issues/193)).

## [1.2.0] - 2026-12-22

The package now runs on macOS 26 too, and on Macs with an Intel processor. No code of an app has to
change.

### Changed

- The minimum platform is macOS 26, on Apple silicon and on Intel, and an app can build the package
  with Swift 6.3 (Xcode 26) too. Every push runs both test suites on macOS 26, on both kinds of Mac
  ([#191](https://github.com/martonpaulo/MacDatePicker/issues/191)).

### Fixed

- At the mini control size, the stepper is 16 points high on macOS 27.3 and later, as the native
  stepper there. Before macOS 27.3 it stays 20 points high, as the native one draws it
  ([#188](https://github.com/martonpaulo/MacDatePicker/issues/188)).

## [1.1.0] - 2026-12-17

The date field now looks like the other inputs of the Mac, and the calendar opens on any month and
year in two clicks. No code of an app has to change; the field is larger, so look at a tight layout
after the update.

### Changed

- The text styles look like the other native inputs of macOS: the height, the fill, the outline
  and the corners of the native text field, and the native stepper, at each control size. In a
  grouped `Form` the stepper stands inside the field's box, as in the native number field with
  arrows. A field with its stepper is wider and higher than in 1.0.0: 24 points high at the
  regular size, as a `TextField` ([#188](https://github.com/martonpaulo/MacDatePicker/issues/188)).
- The field in use shows the system's focus ring. `focusEffectDisabled()` in SwiftUI and
  `focusRingType` in AppKit remove it ([#188](https://github.com/martonpaulo/MacDatePicker/issues/188)).
- The day and the month of the field have two digits in every locale, such as «08/01/2027», so the
  date fills the field. `MacDatePickerFieldFormat(leadingZeros: false)` gives one digit
  ([#188](https://github.com/martonpaulo/MacDatePicker/issues/188)).
- The month and year jump is on by default. `allowsMonthYearJump = false` and
  `macDatePickerMonthYearJump(false)` give the plain title of 1.0.0
  ([#190](https://github.com/martonpaulo/MacDatePicker/issues/190)).
- The dot between the month's arrows is off while the selected date's month is shown
  ([#189](https://github.com/martonpaulo/MacDatePicker/issues/189)).

### Fixed

- A separator of the date no longer touches the number before it
  ([#188](https://github.com/martonpaulo/MacDatePicker/issues/188)).
- In a grouped `Form`, the field stands on its label's line
  ([#186](https://github.com/martonpaulo/MacDatePicker/issues/186)).
- The control's accessibility frame and its stepper end where its alignment rectangle ends
  ([#187](https://github.com/martonpaulo/MacDatePicker/issues/187)).

## [1.0.0] - 2026-12-14

The first release, and the finished product. MacDatePicker is a drop-in date and time picker for
macOS 27 and later: the native control's parameters and behaviour, with a month grid in the look of
the iOS calendar. It is one Swift package with one library product, `MacDatePicker`, for AppKit
and SwiftUI, with no dependency and no bundled image, font or other resource.

### Added

- `MacDatePickerControl`, the AppKit control. It has every property of `NSDatePicker`, with the
  same names, types and defaults: `dateValue`, `timeInterval`, `minDate`, `maxDate`,
  `datePickerStyle`, `datePickerMode`, `datePickerElements`, `calendar`, `locale`, `timeZone`,
  `isBezeled`, `isBordered`, `drawsBackground`, `backgroundColor`, `textColor` and
  `presentsCalendarOverlay`. The target and action, the `delegate` (a `MacDatePickerDelegate`,
  whose one optional method validates a proposed date), the Cocoa bindings of `NSDatePicker` and
  key-value observing of `dateValue`, `timeInterval`, `minDate` and `maxDate` work as they do
  natively. It loads from a nib or an archive with its default values, and it is `open` for a
  subclass, as `NSDatePicker` is. Its Objective-C name is `MacDatePickerControl`, with no module,
  as an AppKit class's, and the raw values of its public enumerations never change.
- `MacDatePicker`, the SwiftUI view, with every initializer of `DatePicker`: a
  `LocalizedStringKey`, a `LocalizedStringResource`, a string or a label view; with or without
  `in:` and a closed, from or through range; and `displayedComponents`. `macDatePickerStyle(_:)`
  takes the five system styles (`.automatic`, `.field`, `.stepperField`, `.compact`,
  `.graphical`) or a style of the app's own, written as a `MacDatePickerStyle` with
  `makeBody(configuration:)`, as `DatePickerStyle` is.
- `MacMultiDatePicker`, with the initializers of `MultiDatePicker`, including its ranges `a..<b`,
  `a...` and `..<b`.
- The text styles: an editable field with one segment for each part of the date and a stepper,
  with the keys, sizes and limits of the native field, in the order, separators, words and digits
  of the locale, mirrored for a right-to-left locale, and an optional calendar overlay in a
  panel under the field that never takes the keyboard, which Escape, Tab or a click outside it
  closes. In SwiftUI, `controlSize(_:)` gives them the native font and size at each control size.
  The field with its stepper takes the native room and alignment, a focused field draws no
  focus ring and marks its segment in the system's selected content colour, and the stepper has the
  grey ground and the arrows of the native stepper.
- The graphical style: the month grid, drawn in the look of the iOS calendar (each day a circle,
  the selection a filled circle of the tint or the accent colour, today a light circle of the tint
  behind its number, a bold month title, arrows on targets of 28 points), beside an analogue clock with its AM/PM word in every locale, which a click or the first
  letter of the word changes. The title writes the month in full where it fits; one with no room
  takes the locale's short month name, then loses its era, and only then is cut with an ellipsis,
  in the same font.
- The calendar, the locale and the time zone, from `calendar`, `locale` and `timeZone` in AppKit
  and from the environment in SwiftUI, with calendars other than the Gregorian one. A click, a
  drag or a key keeps the era and the wall-clock time, also on the day of a daylight-saving
  change. The field keeps the native room for the era of the Japanese calendar and for the year of
  the Republic of China calendar.
- Accessibility: the control is one date and time area whose value is the date, and assistive
  technology reaches each day of the month (a button with its full date), each segment of the
  field, the stepper and the clock. The month is navigated with the arrow keys, by day and by week,
  and Full Keyboard Access works. The month's arrows are named in Foundation's words for the month
  before and after, and each change the person makes is announced. Under Increase Contrast, the band of a range, a pressed part and
  the disabled look are stronger.
- The capabilities of the iOS date controls that macOS lacks, each off by default:
  - the month and year jump: `allowsMonthYearJump`, `macDatePickerMonthYearJump(_:)`; the month
    and the year of the title open as two pop-up menus, on a click or with Space, in the graphical
    style and in the calendar overlay;
  - a date that can be absent: the `optionalDate` kind of `selectionKind`, `selectedDate`, or a
    `Binding<Date?>`; the field shows dashes, and Delete clears the date; with
    `allowsDeselectingDate` or `macDatePickerDateDeselection(_:)`, a click on the selected day
    clears it too;
  - several days and a whole week: the `multipleDates` and `weekOfYear` kinds, `selectedDates` and
    `selectedWeekOfYear`, `MacMultiDatePicker` and `MacDatePicker(weekOfYear:)`;
  - unavailable days: `canSelectDate`, `macDatePickerSelectableDates(_:)`;
  - marks on days, a dot or an image in three sizes: `dayMark`, `reloadDayMarks(for:)`,
    `macDatePickerDayMarks(_:)`;
  - the minute interval: `minuteInterval`, `roundsToMinuteInterval`,
    `macDatePickerMinuteInterval(_:rounds:)`;
  - the visible month: `visibleDateComponents`, `visibleDateComponentsDidChange` and
    `macDatePickerVisibleDateComponents(_:)`, as `UICalendarView.visibleDateComponents`.
- The capabilities developers ask for and neither native control has:
  - a length of time: the `duration` kind, `duration` and `maxDuration`, as hours, minutes and
    seconds with no date, and `MacDatePicker(duration:)` for a `TimeInterval` or a `Duration`;
    off by default;
  - a display format for the text styles: `fieldFormat`, a `MacDatePickerFieldFormat` with leading
    zeros, a weekday, a 12-hour or 24-hour clock, or the year alone, and
    `macDatePickerFieldFormat(_:)`; off by default;
  - the selected segment of the field, read and set by code: `selectedElement`, a
    `MacDatePickerElement`, `selectedElementDidChange` and `macDatePickerSelectedElement(_:)`;
    the first segment in reading order by default;
  - Undo and Redo of each change the person makes: `allowsUndo`, `macDatePickerUndo(_:)`; off by
    default;
  - Copy, Paste and Cut in the text styles, from the keyboard, the Edit menu and a context menu:
    `allowsCopyAndPaste`, `macDatePickerCopyAndPaste(_:)`. On by default: they change nothing
    until the person uses them.
- In SwiftUI, what `DatePicker` lacks and `NSDatePicker` has: the seconds
  (`macDatePickerSeconds(_:)`), the bezel (`macDatePickerBezeled(_:)`), the border
  (`macDatePickerBordered(_:)`), the background (`macDatePickerBackground(_:)`) and the text
  colour (`macDatePickerTextColor(_:)`). The selection follows `tint(_:)`, as `tintColor` on the
  control.
- A DocC catalog: a getting-started article, the member-by-member mapping from `NSDatePicker` and
  `DatePicker`, an article for each capability, and one about time zones. Its code examples are
  also tests of the package.

### Known limits

- macOS 27 or later only. There is no iOS version.
- The native control is part of AppKit and adds nothing to an app. MacDatePicker adds its own
  compiled code, at most 768 KiB (786,432 bytes) to an app built in release.
- The month and clock take more room than the native graphical style. When disabled, the whole
  control is dimmed; the native control dims its title alone.
- The control ignores the font, the dynamic type sizes and the layout direction of the
  environment, as the native control does.
- The accessibility tree is tested from the window down in AppKit. The speech of VoiceOver and the
  tree inside a SwiftUI host are checked by reading the code, not by a test.

[Unreleased]: https://github.com/martonpaulo/MacDatePicker/compare/1.2.0...HEAD
[1.2.0]: https://github.com/martonpaulo/MacDatePicker/compare/1.1.0...1.2.0
[1.1.0]: https://github.com/martonpaulo/MacDatePicker/compare/1.0.0...1.1.0
[1.0.0]: https://github.com/martonpaulo/MacDatePicker/releases/tag/1.0.0
