# Changelog

All notable changes to MacDatePicker are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the versions follow
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- The package, with a rules target that builds on Linux and a control target for macOS. Neither
  holds the date picker yet.
- Selection rules in the rules target: the allowed dates from `minDate` and `maxDate`, clamping, and a range as `dateValue` plus `timeInterval`.
- Month navigation: the months before and after, and the month of today or the selection, kept inside the allowed dates.
- The clock face model: hand angles, hour numerals in the locale's digits and the AM/PM symbol.
- The typing field's segments for every element set, in the locale's order, and stepping one segment with wrap-around inside the allowed dates.
- The minute interval rule of the iOS extensions: a valid interval, rounding down to it with the seconds kept, and the next allowed minute for a stepper or a clock hand. Off by default.
- The day selections of the iOS extensions: several separate days, an optional day that can be cleared, and a whole week by its week of the year. Off by default.
- Unavailable days of the iOS extensions: a rule that refuses single days inside the allowed range, and arrow keys that skip refused days and stop at the range's end. Off by default.
- The month and year jump of the iOS extensions: the years and months inside the allowed range for any calendar, and a year-and-month value. Off by default.
- The keyboard rules of the typing field: stepping one segment on the minute interval, typing digits into a segment with the value clamped, and moving between segments, mirrored for right-to-left.
- The text styles of the AppKit control: an editable field with one segment per part of the date and a stepper, with the keys, sizes and limits of the native field, right-to-left locales, other calendars and an optional calendar pop-up. Each segment and the stepper are separate elements for assistive technology.
- Marks on days in the month grid: a dot, an image or a custom view, given by the app per day and kept across selections. Off by default.
- The parity lists in `docs/parity`: every public member of the native macOS and iOS date controls, read from Apple's documentation, with a test that rejects a malformed or repeated entry.
- The parity check: a test fails when the package lacks a member of the native macOS date picker that `docs/parity/macos.json` lists, unless the list records it as an exception or as missing, with its reason. The iOS list is documentation only.
- `MacDatePicker` initializers that take a `LocalizedStringResource` title, as `DatePicker` has.
- The minute interval on the control: `minuteInterval` and `roundsToMinuteInterval`, as on `UIDatePicker`. The minute segment, the stepper and the clock's minute hand follow the interval, and `dateValue` reads rounded down to it. Off by default.
- Unavailable days on the control: `canSelectDate`, as the `canSelectDate` methods of `UICalendarView`. The month draws a refused day dimmed, a press does nothing, the arrow keys go past it and assistive technology reads it as unavailable. Off by default.
- Selection kinds on the control, as `UICalendarView`: `selectionKind` with an optional date (`selectedDate`, cleared with Delete or forward Delete), several separate days (`selectedDates`, picked as in a Mac list: a click selects only that day, Command-click adds or removes one, Shift-click adds the days up to it, and Space or Return toggles the focused day) and a whole week (`selectedWeekOfYear`), drawn in the month of the graphical style. Off by default.
- Marks on days on the control: `dayMark` gives a `MacDatePickerMark` (a dot or an image, in three sizes) per day, drawn under the day number, and `reloadDayMarks(for:)` asks again for the days named. The answers are kept, so a redraw asks nothing. Off by default.
- The month and year jump on the control: with `allowsMonthYearJump`, a click on the month title opens a menu of the months and years inside the limits. Off by default. A field of a month and a year alone is the native `.yearMonth` element set.
- The extensions in SwiftUI: the modifiers `macDatePickerMinuteInterval(_:rounds:)`, `macDatePickerSelectableDates(_:)`, `macDatePickerDayMarks(_:)` and `macDatePickerMonthYearJump(_:)`; `MacDatePicker` initializers for an optional date and a week of the year; and `MacMultiDatePicker`, with the initializers of `MultiDatePicker`.
- The frame and the colours of the AppKit control in SwiftUI, which `DatePicker` lacks: `macDatePickerBezeled(_:)`, `macDatePickerBordered(_:)`, `macDatePickerBackground(_:)` and `macDatePickerTextColor(_:)`.
- A colour for the selection: `tintColor` on the control, the system accent colour by default, which follows SwiftUI's `tint(_:)` in a `MacDatePicker`.
- No date in the text styles, for the `optionalDate` kind of `selectionKind`: each segment shows dashes, forward Delete clears the date, Delete clears it once the selected segment has no digit left, and a step or a typed value starts from today. A `MacDatePicker` bound to an optional date keeps its style. Off by default.
- A display format for the text styles: `fieldFormat` takes a `MacDatePickerFieldFormat` with leading zeros on or off, a weekday, a 12-hour or 24-hour clock, or the year alone, and `macDatePickerFieldFormat(_:)` sets it in SwiftUI. The segments stay editable, and the weekday is a segment whose step moves the day. Off by default: without it the field is the native one.
- Copy, Paste and Cut in the text styles: Command with C, V and X, the app's Edit menu and a context menu with the system's own titles. Copy writes the date as the field shows it; Paste reads that format or ISO 8601, keeps the date inside the limits, asks the delegate and sends the action for a real change; a text that is no date changes nothing and the alert sound plays; Cut exists only in the `optionalDate` kind. On by default; `allowsCopyAndPaste` and `macDatePickerCopyAndPaste(_:)` turn them off.
- Seconds in SwiftUI: `macDatePickerSeconds(_:)` shows and edits the seconds of a `MacDatePicker` that shows the time, in place of `DatePickerComponents.hourMinuteAndSecond`, which macOS lacks ([#9](https://github.com/martonpaulo/MacDatePicker/issues/9)).
- Cocoa bindings and key-value observing on the control, as `NSDatePicker`: every binding the native control exposes (`value`, `minValue`, `maxValue`, `textColor`, `enabled` and those of every control), with the null placeholder, and `dateValue`, `timeInterval`, `minDate` and `maxDate` told to an observer once for each change, by code or by the person ([#8](https://github.com/martonpaulo/MacDatePicker/issues/8)).
- The selected segment of the field, read and set by code: `selectedElement` on the control, a `MacDatePickerElement`, observable under the key `selectedElement`, with `selectedElementDidChange` when the person selects another segment and `macDatePickerSelectedElement(_:)` as a binding in SwiftUI. Assistive technology reports the same segment as selected ([#6](https://github.com/martonpaulo/MacDatePicker/issues/6)).
- A documentation article about time zones: what `dateValue` is, how `calendar`, `locale` and `timeZone` change what is shown, and the three common mistakes with a correct example each, every example also a test of the rules target.
- A demo app in the package, `MacDatePickerDemo`, which is no product: every style and capability in AppKit and in SwiftUI beside the native control, with a Debug menu for the appearance, the locale and the layout direction. `make demo` opens it ([#14](https://github.com/martonpaulo/MacDatePicker/issues/14)).
- The duration rule in the rules target, for the duration field: a length of time from 0 to a stated longest in hours, minutes and seconds, stepped with carry and stopped at both ends, the minutes on the minute interval, typed digits, and the separators and digits of the locale. The field itself is not built yet.
- The measurements against the native control, on a Mac: `make measure` times a change and its redraw, one line per extension, the growth of a sample app, the controls a pointer acts on and the accessibility elements into `docs/measurements.json`, and `make measure-readme` writes the README section from it, which `make validate` checks is current.

### Changed

- **Breaking:** `MacDatePickerStyle` is a protocol, as SwiftUI's `DatePickerStyle`, and no longer an enum. The five system styles are types (`MacDefaultDatePickerStyle`, `MacFieldDatePickerStyle`, `MacStepperFieldDatePickerStyle`, `MacCompactDatePickerStyle`, `MacGraphicalDatePickerStyle`) with the same short names, so `.macDatePickerStyle(.compact)` is unchanged. An app writes a style of its own with `makeBody(configuration:)` and a `MacDatePickerStyleConfiguration`. Code that stored or compared a `MacDatePickerStyle` value must name a style type ([#12](https://github.com/martonpaulo/MacDatePicker/issues/12)).

### Fixed

- The calendar overlay of an empty field marks no day and shows the month of today, and a day picked there takes today's time of day ([#13](https://github.com/martonpaulo/MacDatePicker/issues/13)).
- A field taken out of its window while it has the focus no longer draws its selection, and closes its calendar overlay ([#6](https://github.com/martonpaulo/MacDatePicker/issues/6)).
- Escape closes the calendar overlay of a text style, keeps the value and leaves the keys with the field. Without an overlay the key still goes to the next responder, as natively ([#10](https://github.com/martonpaulo/MacDatePicker/issues/10)).
- `selectedDates` and the binding of `MacMultiDatePicker` mark every day they are given, whatever its `isLeapMonth` flag and its other components, and read the days back in one form: a day read with `Calendar.dateComponents(_:from:)` was not marked ([#19](https://github.com/martonpaulo/MacDatePicker/issues/19)).
- `isBezeled` and `isBordered` read as the native switches after every change: the control has one frame at a time, so turning the border on turns the bezel off. In SwiftUI `macDatePickerBordered()` gives the border in either order with `macDatePickerBezeled(false)`, and alone: written after it, as its documentation said, it gave no border ([#20](https://github.com/martonpaulo/MacDatePicker/issues/20)).
- The compact style is a field with a stepper, as the native `CompactDatePickerStyle` on macOS, which makes an `NSDatePicker` in the `textFieldAndStepper` style with the calendar overlay: it was a field without a stepper ([#21](https://github.com/martonpaulo/MacDatePicker/issues/21)).
- The month takes its order from the locale alone, as the native control: a right-to-left locale mirrors the days, the title and the arrows in AppKit and in SwiftUI, and a layout direction (`userInterfaceLayoutDirection`, SwiftUI's `layoutDirection`) moves nothing. The month stays at the left of the clock. Before, the AppKit control never mirrored and the SwiftUI view followed the layout direction, so the two forms differed ([#22](https://github.com/martonpaulo/MacDatePicker/issues/22)).
- Assistive technology reaches the parts of the control from the window down: the control answers as one date and time area whose value is the date, as the native one, and holds the month with each day, the clock, the field with each segment and the stepper. Before, the walk stopped at the control and reached none of them ([#24](https://github.com/martonpaulo/MacDatePicker/issues/24)).
