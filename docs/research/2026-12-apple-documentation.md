# What Apple documents about its date controls

Status: current, read on 2026-12-08 from developer.apple.com.

Type: research

The public contract of the native controls, as Apple's documentation states it, and what each
statement means for MacDatePicker. Behaviour that the documentation does not state is in
[the behaviour study](2026-12-native-picker-behaviour.md).

## Contents

- [macOS: `NSDatePicker`](#macos-nsdatepicker)
- [SwiftUI: `DatePicker` and its styles](#swiftui-datepicker-and-its-styles)
- [iOS: `UIDatePicker`](#ios-uidatepicker)
- [iOS: `UICalendarView`](#ios-uicalendarview)
- [Human Interface Guidelines](#human-interface-guidelines)
- [Not stated anywhere](#not-stated-anywhere)

## macOS: `NSDatePicker`

| Documented | Source | For MacDatePicker |
| :--- | :--- | :--- |
| The control forwards to an `NSDatePickerCell`, which implements most of it. | [`NSDatePicker`](https://developer.apple.com/documentation/appkit/nsdatepicker) | The package has no cell. It offers the control's own members; the cell's members are in the parity list as «not offered, with the reason». |
| `timeInterval` is the length of the range that starts at `dateValue`, and is 0 outside range mode. | [`timeInterval`](https://developer.apple.com/documentation/appkit/nsdatepicker/timeinterval) | The same: a single date always reports 0. |
| `minDate` and `maxDate` are `nil` for no limit. | [`minDate`](https://developer.apple.com/documentation/appkit/nsdatepicker/mindate) | The same, through `SelectionRules.allowedDates`. |
| The delegate is asked on each change the person attempts and may replace the proposed date and interval. The proposed values already lie between `minDate` and `maxDate`; a delegate that changes them must keep them there. | [`datePickerCell(_:validateProposedDateValue:timeInterval:)`](https://developer.apple.com/documentation/appkit/nsdatepickercelldelegate/datepickercell(_:validateproposeddatevalue:timeinterval:)) | Clamp first, then ask the delegate, then use its answer. |
| `presentsCalendarOverlay` is off by default, exists since macOS 10.15.4, and shows a graphical calendar only for the text styles, when a calendar element is selected. | [`presentsCalendarOverlay`](https://developer.apple.com/documentation/appkit/nsdatepicker/presentscalendaroverlay) | The overlay is the package's own month view in a popover. |

## SwiftUI: `DatePicker` and its styles

| Documented | Source | For MacDatePicker |
| :--- | :--- | :--- |
| The picker binds to a `Date` and takes a title or a label, `in:` ranges and `displayedComponents`. | [`DatePicker`](https://developer.apple.com/documentation/swiftui/datepicker) | The same initializers. |
| `field`: an editable field. Apple says to prefer `stepperField` unless the app must hide the stepper. | [`field`](https://developer.apple.com/documentation/swiftui/datepickerstyle/field) | Both exist; the stepper one is the default text style. |
| `stepperField`: a field with a stepper that moves the selected component. macOS only. | [`stepperField`](https://developer.apple.com/documentation/swiftui/datepickerstyle/stepperfield) | Option B of the comparison sheet. |
| `graphical`: an interactive calendar or clock. | [`graphical`](https://developer.apple.com/documentation/swiftui/datepickerstyle/graphical) | The month and clock views. |
| `compact`: on macOS since 10.15.4; «some variants may include rich editing controls in a pop up». | [`compact`](https://developer.apple.com/documentation/swiftui/datepickerstyle/compact) | A field with a stepper whose pop-up is the month. The documentation does not name the parts; SwiftUI makes an `NSDatePicker` with `textFieldAndStepper` and `presentsCalendarOverlay`, measured on macOS 27 ([#21](https://github.com/martonpaulo/MacDatePicker/issues/21)). |
| `MultiDatePicker` binds to a `Set<DateComponents>` and takes a range of dates. Not available on macOS. | [`MultiDatePicker`](https://developer.apple.com/documentation/swiftui/multidatepicker) | An extension: several separate days, as a set of day components. |

## iOS: `UIDatePicker`

| Documented | Source | For MacDatePicker |
| :--- | :--- | :--- |
| `minuteInterval` must divide 60 evenly; if not, the default is used. Default and minimum 1, maximum 30. | [`minuteInterval`](https://developer.apple.com/documentation/uikit/uidatepicker/minuteinterval) | The same rule, in the stepper and on the clock hand. |
| `roundsToMinuteInterval`, on by default: the date always aligns with the interval. When off, a change to the date ignores the interval. | [`roundsToMinuteInterval`](https://developer.apple.com/documentation/uikit/uidatepicker/roundstominuteinterval) | The same, with the same default once an interval is set. |
| `countDownDuration` is in seconds, shows hours and minutes only, defaults to 0, and is at most 23 hours 59 minutes (86,340 seconds). | [`countDownDuration`](https://developer.apple.com/documentation/uikit/uidatepicker/countdownduration) | The same limits, as a field of hours and minutes with a stepper. |
| The year-and-month mode works only with the wheels style and raises an exception otherwise. | [`yearAndMonth`](https://developer.apple.com/documentation/uikit/uidatepicker/mode/yearandmonth) | On the Mac it is a month and year field with a stepper, and the jump list of the month view. Nothing raises. |

## iOS: `UICalendarView`

| Documented | Source | For MacDatePicker |
| :--- | :--- | :--- |
| It shows and selects dates only, never a time: one date, several dates, or none. | [`UICalendarView`](https://developer.apple.com/documentation/uikit/uicalendarview) | The month view takes these as selection kinds; the clock stays separate. |
| `availableDateRange` defaults to the distant past through the distant future. | [`availableDateRange`](https://developer.apple.com/documentation/uikit/uicalendarview/availabledaterange) | The same as no `minDate` and no `maxDate`. |
| The visible month is set with date components, must lie inside the available range, and uses the view's own calendar when the components name another. | [`setVisibleDateComponents(_:animated:)`](https://developer.apple.com/documentation/uikit/uicalendarview/setvisibledatecomponents(_:animated:)) | The visible month can be set and observed; a month outside the range is clamped. |
| A delegate can refuse a date; the view draws a refused date as disabled. | [`multiDateSelection(_:canSelectDate:)`](https://developer.apple.com/documentation/uikit/uicalendarselectionmultidatedelegate/multidateselection(_:canselectdate:)) | Unavailable days look disabled and a key skips them. |
| A whole week is selected by its week of the year and its year. Since iOS 18. | [`UICalendarSelectionWeekOfYear`](https://developer.apple.com/documentation/uikit/uicalendarselectionweekofyear) | A week selection kind. |
| A delegate gives a decoration for a date, and decorations are reloaded for the dates named. | [`calendarView(_:decorationFor:)`](https://developer.apple.com/documentation/uikit/uicalendarviewdelegate/calendarview(_:decorationfor:)) | Marks on days, redrawn only for the days named. |
| `fontDesign` defaults to the default design. | [`fontDesign`](https://developer.apple.com/documentation/uikit/uicalendarview/fontdesign) | A font design parameter with the same default. |

## Human Interface Guidelines

From [Pickers](https://developer.apple.com/design/human-interface-guidelines/pickers).

- macOS has two styles. The textual one suits limited space and exact dates. The graphical one suits browsing days, selecting a range of dates, or when a clock face fits the app.
- Show a picker in context, near the field being edited: at the bottom of a window or in a popover. Do not change views to show it.
- Consider a larger minute interval, as long as it divides 60 evenly.
- The values a date picker shows, and their order, depend on the person's region.

## Not stated anywhere

The documentation says nothing about keyboard handling, hit areas, the focus ring, dragging, the
accessibility tree or the sizes of the graphical style. Those come from the behaviour study.
