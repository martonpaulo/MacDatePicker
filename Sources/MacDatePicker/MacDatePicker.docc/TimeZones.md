# Time zones

How the picker shows a date in a time zone, and the three mistakes that make a picked date look
wrong.

## Overview

The picker holds an instant, not a clock time. The calendar, the locale and the time zone decide
only how that instant is shown and how a typed or clicked part changes it. Each example below is
also a test of the package, `TimeZoneArticleTests`, which runs the field rules the control draws
with.

### What the value is

``MacDatePickerControl/dateValue`` is a Foundation `Date`: a number of seconds from a fixed
reference instant. It has no time zone. Two people in New York and Tokyo who look at the same
`Date` see the same moment, written with two different clock times:

```swift
var newYork = Calendar(identifier: .gregorian)
newYork.timeZone = TimeZone(identifier: "America/New_York")!
let meeting = newYork.date(
    from: DateComponents(
        year: 2026, month: 12, day: 8, hour: 14, minute: 30
    )
)!

picker.dateValue = meeting

// Shows 08/12/2026, 14:30 (en_GB):
picker.timeZone = TimeZone(identifier: "America/New_York")

// Shows 09/12/2026, 04:30; dateValue is unchanged:
picker.timeZone = TimeZone(identifier: "Asia/Tokyo")
```

### How the calendar, the locale and the time zone change what is shown

The control resolves one calendar and shows every part of the date in it:

1. It starts from ``MacDatePickerControl/calendar``, or the person's current calendar when that is
   `nil`.
2. ``MacDatePickerControl/locale``, when set, replaces the calendar's locale. The locale gives the
   order of the parts, the separators, the words and the digits. It never moves the time.
3. ``MacDatePickerControl/timeZone``, when set, replaces the calendar's time zone. It is the only
   setting that moves the time shown.

So a `timeZone` set on the control wins over the time zone of the calendar it is given:

```swift
var tokyoCalendar = Calendar(identifier: .gregorian)
tokyoCalendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
picker.calendar = tokyoCalendar
// The field shows New York time:
picker.timeZone = TimeZone(identifier: "America/New_York")
```

In SwiftUI, ``MacDatePicker/MacDatePicker`` takes the three values from the environment, as `DatePicker` does:

```swift
MacDatePicker("Meeting", selection: $meeting)
    .environment(\.timeZone, TimeZone(identifier: "America/New_York")!)
```

A step, a typed digit or a click on a day changes the date in that resolved calendar. Moving the
hour from 23 to 0 in New York gives the next day in New York, whatever day it is in UTC.

### Mistake 1: reading the printed date

`print(date)` and `date.description` always write the instant in UTC. A time of 14:30 picked in
New York prints as `2026-12-08 19:30:00 +0000`, or as `2026-12-08 7:30:00 PM +0000` on a Mac set
to the 12-hour clock. The picker did not change the time: the printed text is in another time zone.
To show or log the picked time, format it with the same time zone as the picker:

```swift
let formatter = DateFormatter()
formatter.locale = Locale(identifier: "en_US_POSIX")
formatter.timeZone = TimeZone(identifier: "America/New_York")
formatter.dateFormat = "yyyy-MM-dd HH:mm"
// The label reads "2026-12-08 14:30":
label.stringValue = formatter.string(from: picker.dateValue)
```

### Mistake 2: building a date in another time zone than the one shown

A date made with one calendar and shown in a picker with another time zone shows a different
clock time, and sometimes a different day. Midnight on 8 December made with a UTC calendar shows
as 7 December, 19:00 in a New York picker. Build the date with a calendar in the picker's own
time zone:

```swift
var calendar = Calendar(identifier: .gregorian)
// The picker's time zone:
calendar.timeZone = TimeZone(identifier: "America/New_York")!
let day = DateComponents(year: 2026, month: 12, day: 8)
picker.dateValue = calendar.date(from: day)!
// shows 08/12/2026, 00:00
```

### Mistake 3: a day that moves

A day with no time, such as a birthday, picked in one time zone and shown in another can move to
the day before or after. 15 March picked in Tokyo is the first instant of 15 March in Tokyo, which
is still 14 March in New York. For a value that is a day alone, keep the time zone fixed, both in
the picker and wherever the value is read, or store the day as `DateComponents`:

```swift
picker.timeZone = .gmt
picker.datePickerElements = .yearMonthDay

var utc = Calendar(identifier: .gregorian)
utc.timeZone = .gmt
let day = utc.dateComponents(
    [.year, .month, .day],
    from: picker.dateValue
)
// DateComponents(year: 2026, month: 3, day: 15),
// the same day in every time zone
```

``MacMultiDatePicker`` already gives its days as `DateComponents`, as `MultiDatePicker` does.

### What differs from the native control

Nothing that is known. The control has the same `calendar`, `locale` and `timeZone` properties as
`NSDatePicker`, each `nil` by default, and `timeZone` moves the time shown as the native one
does. The `timeZone` element flag of `NSDatePicker.ElementFlags` draws nothing in either control:
it adds no segment and changes no size.
