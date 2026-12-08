# What the Mac date picker lacks, and what MacDatePicker could add

Status: current, read and observed on 2026-12-08. No capability here is decided: the owner chooses which ones enter.

Type: research

Three questions. How do Apple's Mac controls differ from their iOS pairs? What do other Mac
controls and apps offer that `NSDatePicker` lacks? What do people complain about? The answers end
in one ranked table.

The earlier notes cover the native members
([documentation](2026-12-apple-documentation.md)), the native behavior
([graphical](2026-12-native-picker-behaviour.md), [text styles](2026-12-native-picker-internals.md))
and the [iOS controls](2026-12-ios-controls-behaviour.md). This note does not repeat them.

## Contents

- [How each claim was checked](#how-each-claim-was-checked)
- [Mac controls and their iOS pairs](#mac-controls-and-their-ios-pairs)
- [The pattern](#the-pattern)
- [Our iOS extensions, judged as Mac controls](#our-ios-extensions-judged-as-mac-controls)
- [What `NSDatePicker` does for each capability](#what-nsdatepicker-does-for-each-capability)
- [What Apple's Mac apps offer](#what-apples-mac-apps-offer)
- [What comparable components offer](#what-comparable-components-offer)
- [Complaints, counted](#complaints-counted)
- [Ranked capabilities](#ranked-capabilities)
- [Not verified](#not-verified)

## How each claim was checked

| Code | Method |
| :--- | :--- |
| H | A header of the macOS 27.2 SDK: AppKit, or the UIKit that Mac Catalyst uses. |
| P | A `swift` script with an `NSDatePicker` in a window that was never shown, on macOS 27.2. The script is `.scratch/research-gaps/probe.swift`, which Git ignores. |
| G | Apple's Human Interface Guidelines (HIG), read from the JSON form of each page. |
| D | A documentation or support page, opened and read. |
| Q | A question, issue or post, opened and read. |
| S | Found by a web search and not opened. Treat it as a lead, not as a fact. |
| I | Inferred, or from memory. Not checked. |
| C | The package's sources, searched on 2026-12-08. Another change was in progress, so a row can be out of date. |

## Mac controls and their iOS pairs

| Pair | Only the Mac control has | Only the iOS control has | How |
| :--- | :--- | :--- | :--- |
| `NSDatePicker`, `UIDatePicker` with `UICalendarView` | A typing field with segments and a stepper. A range mode. Seconds. A clock face. A calendar overlay under the field. | A minute interval. A countdown. Several dates, a week, or no date. Unavailable days. Decorations. A year and month mode. | H, earlier notes |
| `NSColorWell`, `UIColorWell` | Drag and drop of a color between wells. Three styles. A pull-down action of its own. `color` is never `nil`. | A title for the picker. `selectedColor` can be `nil`, so the well can be empty. | H, [G](https://developer.apple.com/design/human-interface-guidelines/color-wells) |
| `NSPopUpButton`, a `UIButton` with a menu | A pull-down form in the same class. Menu items that enable themselves. | Nothing: the menu button reaches the same result with `showsMenuAsPrimaryAction` and `changesSelectionAsPrimaryAction`. | H |
| `NSStepper`, `UIStepper` | Nothing in the members: `increment`, `valueWraps` and `autorepeat` match `stepValue`, `wraps` and `autorepeat`. The HIG adds Shift-click for a step ten times larger. | `isContinuous`. | H, [G](https://developer.apple.com/design/human-interface-guidelines/steppers) |
| `NSSlider`, `UISlider` | Tick marks, with «tick mark values only». A circular type. A larger step with Option (`altIncrementValue`). | Images at both ends of the track. Ticks arrived only in iOS 26 (`trackConfiguration`). | H, [G](https://developer.apple.com/design/human-interface-guidelines/sliders) |
| `NSSegmentedControl`, `UISegmentedControl` | Four tracking modes: one, any, momentary, momentary with acceleration. A menu on a segment. Spring loading. Four ways to distribute widths. | An action for each segment. | H, [G](https://developer.apple.com/design/human-interface-guidelines/segmented-controls) |
| `NSSearchField`, `UISearchTextField` | A menu of recent searches that the control saves itself. A choice of when the text is sent. | Tokens inside the field. | H |
| `NSComboBox`, `NSTokenField` | They exist only on the Mac: a typed value with a list of choices, and typed text that becomes tokens. | No pair. | [G](https://developer.apple.com/design/human-interface-guidelines/combo-boxes), [G](https://developer.apple.com/design/human-interface-guidelines/token-fields) |
| `NSTextField`, `UITextField` | An expansion tooltip for clipped text. | A Clear button at the trailing end (`clearButtonMode`). | H, [G](https://developer.apple.com/design/human-interface-guidelines/text-fields) |

## The pattern

The HIG states the difference in [Designing for macOS](https://developer.apple.com/design/human-interface-guidelines/designing-for-macos) (G).
People use a Mac mainly with a keyboard and a pointing device. The page asks for keyboard-only
work styles, for «pixel-perfect» selections with the pointer, and for less modality.

From the pairs above, five rules follow. They are an inference from the table, not a quotation.

1. **The Mac control lets people type the value.** The date field, the combo box and the token
   field all take typing. The iOS pair opens a second surface: wheels, a modal calendar, a menu.
2. **The Mac control adds modifier keys.** Shift extends a range, Option or Shift makes a larger
   step, and Command adds to a selection in lists. An iOS control has only a tap.
3. **The Mac control takes part in the system's data flow.** A color well takes a dragged
   color. The HIG asks to let people provide data «by dragging and dropping it or by pasting it»
   ([Entering data](https://developer.apple.com/design/human-interface-guidelines/entering-data), G).
4. **The Mac control is small and stays in place.** It has control sizes, and it opens a popover
   or a menu beside itself. The iOS pair is large and often covers the screen.
5. **The iOS control accepts an empty value more often.** `UIColorWell` and `UICalendarView` can
   hold no value, and a text field has a Clear button. The Mac pairs always hold a value.

Rule 5 is the one gap where iOS leads in capability, not only in look. The complaints below
confirm it for the date picker.

## Our iOS extensions, judged as Mac controls

| Extension | Makes sense on the Mac | The Mac form | Evidence |
| :--- | :--- | :--- | :--- |
| Minute interval | Yes. | The stepper and the Up and Down keys step by the interval, and the clock hand stops on it. Built this way. | The HIG recommends it for every platform ([Pickers](https://developer.apple.com/design/human-interface-guidelines/pickers), G). One Stack Overflow question asks for «my step sizes» ([15948943](https://stackoverflow.com/questions/15948943), Q). |
| Unavailable days | Yes. | Dimmed days that a click and a key skip. Built this way. | One question asks to gray the days before today ([6739203](https://stackoverflow.com/questions/6739203), Q). |
| Month and year jump | Yes, and it has the strongest evidence of the six. | A menu on the month title, as a pop-up button. Built this way. Never the wheels. | «It is not possible to jump to a specific year or month» and the arrows are «quite small and hard to click» ([29606713](https://stackoverflow.com/questions/29606713), Q). |
| Several days | Yes, but the click rule is the iOS one. | On the Mac, a plain click selects one item, and Command with a click adds or removes one. Lists, tables and the Finder work this way (I). Today a plain click toggles a day (C). | One question asks to select days 3, 5 and 18 ([27681049](https://stackoverflow.com/questions/27681049), Q). |
| Optional single day | Yes: it answers the most repeated request for a capability. But the way to clear is the iOS one. | The Mac ways to clear are the Delete key and a clear button, as in a search field. A second click that clears is a tap rule. The text field also needs an empty look. No Delete handling and no empty field were found (C). | See [Complaints, counted](#complaints-counted). |
| Week selection | Yes. | A click selects the row. It fits with a column of week numbers, which Calendar on the Mac offers. | One radar asks for a week and year field ([41719568](https://github.com/lionheart/openradar-mirror/issues/20070), Q). |
| Marks on days | Yes. | A dot or an image under the day. The Mac has a pointer, so a mark can also carry a tooltip. iOS has no such thing. | Two questions ask for a color on certain days ([39994023](https://stackoverflow.com/questions/39994023), [34153902](https://stackoverflow.com/questions/34153902), Q). |
| Countdown duration | Yes, with a limit. | A field of hours and minutes with a stepper. Built this way. | The one request found wants hours, minutes and seconds ([10229543](https://stackoverflow.com/questions/10229543), Q). The iOS rule stops at minutes and at 23:59. |
| Font design, animated setters, the visible month | Neutral. | Nothing to change. A Mac control normally takes a `font`. | No request found. |

Two extensions do not fit the Mac as built: the plain click that toggles a day, and the second
click that clears. Both work, but a Mac user expects Command-click and Delete. Adding the Mac
gesture beside the iOS one costs little and removes the mismatch.

## What `NSDatePicker` does for each capability

All rows are method P on macOS 27.2, unless a row names another method.

| Capability | What the native control does |
| :--- | :--- |
| Empty value | None. `objectValue = nil` changes nothing: the date and the text stay. A new picker shows 1 January 2001, not today. |
| Placeholder | None. The control and its cell do not respond to `placeholderString`. |
| Copy and paste | None. The control and the cell do not respond to `copy:`, `cut:` or `paste:`. Command with C, V or Z is not handled. No drag type is registered. |
| Undo | None. After two steps with the Up key, the window's undo manager has nothing to undo. |
| Formatter | Ignored for display. `formatter` is stored, and the segments keep the system format. It changes only `stringValue`: with a formatter, a string in that format sets the date. |
| A date from a string | Ignored without a formatter. `stringValue = "tomorrow"` and `"1/2/2030"` change nothing. |
| Time zone | The `timeZone` property moves the time shown. The `timeZone` element flag is stored and draws nothing: the same text and the same width. |
| Era | The `era` flag is dropped: it reads back as not set. Earlier notes show that the calendar decides the era segment. |
| Control sizes | The text styles follow them: 16, 20, 24, 28 and 36 pt high from mini to extra large. The graphical style is 139 by 148 pt at every size. |
| Scroll to change the month | None. `NSDatePicker` does not override `scrollWheel:`. A scroll event made in code changed neither the picture nor the date. |
| Week numbers | None. No public member, and no private method name holds «week number». |
| Presets and «today» | The graphical style has the small dot between the arrows. It shows a month. It never selects today. No key selects today: `t`, `n`, `+` and `=` do nothing. |
| Context menu | None by default: `menu` and `defaultMenu` are `nil`. One question reports that a menu set on the control never opens ([29044140](https://stackoverflow.com/questions/29044140), Q). Not probed. |
| A larger step with Shift | None. The earlier notes show that Shift with an arrow equals the arrow alone. |
| Error state | None exists to show. The control clamps every change to the limits, so it never holds an invalid date. |
| Range in the text styles | The field never shows the range. `timeInterval` is kept, and only the start date is drawn. |
| Seconds in SwiftUI | `DatePickerComponents.hourMinuteAndSecond` exists only on watchOS ([documentation](https://developer.apple.com/documentation/swiftui/datepickercomponents/hourminuteandsecond), D). AppKit has seconds. The package's SwiftUI form has none (C). |

## What Apple's Mac apps offer

| App | What it offers that the control lacks | How |
| :--- | :--- | :--- |
| Calendar | A setting «Show week numbers» for the Week, Month and Year views. A setting for time zone support, with a time zone for each event. | [Calendar User Guide](https://support.apple.com/guide/calendar/icl26670/mac), D |
| Reminders | A date typed in plain words in the title: «Rent movie on Friday at 4 p.m.». Suggested dates and suggested times as buttons, with «Custom» to open the calendar. A date that is off until a checkbox turns it on. A time zone for the time. | [Reminders User Guide](https://support.apple.com/guide/reminders/remndc729e28/mac), D |
| Numbers | A date typed in any recognized format becomes a date. A missing part gets a default: a time alone takes today's date. A cell has a display format apart from its value, and a duration format. | [Numbers User Guide](https://support.apple.com/guide/numbers/tan23393f3a/mac), D |
| Finder search | Typed criteria with operators: `created:8/16/24`, `modified:<=7/29/24`, and a range of two dates. | [Mac User Guide](https://support.apple.com/guide/mac-help/mh15155/mac), D |
| Finder search, the criteria row | Relative choices such as «within last 30 days» and «today». | S, I |
| Notes | Nothing found about dates. | Not checked |

In the three apps with a date field, the value can be absent. Reminders and Numbers also accept
typed text and convert it to a date. Apple's own apps do not use the plain `NSDatePicker`
for these jobs.

## What comparable components offer

| Component | Offers | How |
| :--- | :--- | :--- |
| Microsoft's Mac date picker in [fluentui-apple](https://github.com/microsoft/fluentui-apple) (982 stars) | An optional start date. A color for the selection. A second calendar under each day, such as a lunar one. An optional text field. | Its `DatePickerController.swift`, Q |
| [React Aria `DatePicker`](https://react-aria.adobe.com/DatePicker) | Segments, as the Mac field has. A `null` value with a placeholder. Unavailable dates. A granularity. A time zone label. An invalid state with a message. Forced leading zeros. | D |
| [Ant Design `DatePicker`](https://ant.design/components/date-picker) | `allowClear`, `presets`, a week, month, quarter or year picker, `status` for an error, `placeholder`, `showWeek`, `showNow`, several dates, a footer, a custom day cell. | D |
| [flatpickr](https://flatpickr.js.org/options/) | Typing (`allowInput`), a display format apart from the value (`altFormat`), `disable` and `enable`, `minuteIncrement`, the modes single, multiple and range, `weekNumbers`. | D |
| [react-day-picker](https://daypicker.dev/selections/selection-modes) | The modes single, multiple and range, and disabled days. | D |
| Things | Plain words in the date popover: «tomorrow», «Monday», «next week», and short forms for weeks, months and years. | [Support article](https://culturedcode.com/things/support/articles/9780167/), D |
| Fantastical | A sentence that becomes an event. | [Help](https://flexibits.com/fantastical/help/adding-events-and-tasks), S |
| [fpotter/ExpandingDatePicker](https://github.com/fpotter/ExpandingDatePicker) (30 stars), [gkopel/nmdatepicker](https://github.com/gkopel/nmdatepicker) (62 stars) | A field that opens a calendar, and colors that the app sets. Both date from before the native overlay or are stale. | Their descriptions, Q |

Every web picker read here has an empty value, a display format, unavailable days and week
numbers. Three of the four have presets or a «now» button.

## Complaints, counted

The count comes from Stack Overflow's API on 2026-12-08. It covers the 78 questions with
`NSDatePicker` in the title. It also covers the 13 questions tagged `swiftui` and `macos` that
mention `DatePicker`.

About 60
of them concern the Mac control. Each was sorted by its title, and 37 were opened and read. A
number in a link is the question's ID. Other sources are added where found.

| Complaint | Questions | Other sources | Notes |
| :--- | ---: | :--- | :--- |
| The display format cannot be set: leading zeros, a weekday, the year alone, a two-digit year, 24-hour time | 5 ([7785331](https://stackoverflow.com/questions/7785331), [35829190](https://stackoverflow.com/questions/35829190), [41253203](https://stackoverflow.com/questions/41253203), 18120914, 33326372) | 2 radars ([23694242](https://github.com/lionheart/openradar-mirror/issues/6867), [41719550](https://github.com/lionheart/openradar-mirror/issues/20071)), 1 .NET MAUI issue ([29099](https://github.com/dotnet/maui/issues/29099)) | The most repeated one. Two questions and one radar say that a formatter does nothing, which the probe confirms. |
| The SwiftUI picker's border or background cannot be removed | 4 ([70998895](https://stackoverflow.com/questions/70998895), [76087489](https://stackoverflow.com/questions/76087489), 77315630, 27861596) | 1 Apple forum thread, where Apple's engineer answers «You can't customize the built-in style» ([774116](https://developer.apple.com/forums/thread/774116)) | AppKit has `isBezeled`. SwiftUI has no way. The package's SwiftUI form has none either (C). |
| The color of the selection or of a day cannot be set | 4 ([39994023](https://stackoverflow.com/questions/39994023), 34153902, [51089100](https://stackoverflow.com/questions/51089100), [61032892](https://stackoverflow.com/questions/61032892)) | Microsoft's picker has `customSelectionColor`. | Marks answer two. SwiftUI's `tint` answers the others. No use of `tint` was found (C). |
| The selected segment cannot be read or set | 4 ([21348825](https://stackoverflow.com/questions/21348825), 39330864, [61721346](https://stackoverflow.com/questions/61721346), [79068849](https://stackoverflow.com/questions/79068849)) | None. | Apps want to start on the day or on the hour. |
| No empty value | 3 ([5487479](https://stackoverflow.com/questions/5487479), [14401755](https://stackoverflow.com/questions/14401755), [36926866](https://stackoverflow.com/questions/36926866)), and 1 for an unknown day or month (1839160) | 3 threads of cocoa-dev from 2006, 2007 and 2014 (S). 1 .NET MAUI issue ([32266](https://github.com/dotnet/maui/issues/32266)). Threads about an optional `Date` in SwiftUI (S). | The most repeated request for a capability, over 18 years. |
| The look, or a wish for another calendar | 4 ([26394740](https://stackoverflow.com/questions/26394740), [29606713](https://stackoverflow.com/questions/29606713), [69097051](https://stackoverflow.com/questions/69097051), 27475862) | «The pathetic little thing that passes as a date picker in macOS» ([Hacking with Swift forum](https://www.hackingwithswift.com/forums/swiftui/how-do-i-make-ios-and-ipados-happy-with-a-graphicaldatepicker-in-a-popover/7495/7497), 2021) | The package's reason to exist. |
| The time zone confuses | 4 ([7212068](https://stackoverflow.com/questions/7212068), [17168884](https://stackoverflow.com/questions/17168884), 17105637, 11080357) | None. | They ask how the property works. None asks for a time zone picker. |
| The picker inside a menu or a table does not take input | 3 ([39944383](https://stackoverflow.com/questions/39944383), 6950645, 76080543) | 1 issue of fluentui-apple about contrast in a menu ([930](https://github.com/microsoft/fluentui-apple/issues/930)) | The first has the most votes of all the Mac questions (9). It is a test case, not a capability. |
| The typed digit becomes final too fast | 2 ([23681808](https://stackoverflow.com/questions/23681808), [27888892](https://stackoverflow.com/questions/27888892)) | None. | «My users are getting stuck typing the digits into the year». It is the 1 second timer of the internals note. |
| The graphical style has one size, or the field clips its digits | 2 ([66093002](https://stackoverflow.com/questions/66093002), [79984082](https://stackoverflow.com/questions/79984082)) | The first is also Apple forum thread [673088](https://developer.apple.com/forums/thread/673088). | The probe confirms the one size. |
| A «today» that selects today | 2 ([11081279](https://stackoverflow.com/questions/11081279), [13754288](https://stackoverflow.com/questions/13754288)) | None. | |
| A larger or custom step | 1 ([15948943](https://stackoverflow.com/questions/15948943)) | 1 feedback report asks for Shift to step 10 minutes ([FB13092620](https://github.com/feedback-assistant/reports/issues/489)) | |
| Jump to a month and year | 1 ([29606713](https://stackoverflow.com/questions/29606713)) | A 2013 cocoa-dev post, and reports about web pickers (S) | Built. |
| Seconds missing in SwiftUI | 0 | [The Eclectic Light Company](https://eclecticlight.co/2024/07/21/last-week-on-my-mac-picking-dates-and-times/), 2024: times set with it «pick their own value for seconds» | |
| A duration picker, separate days, a context menu, a week field | 1 each ([10229543](https://stackoverflow.com/questions/10229543), [27681049](https://stackoverflow.com/questions/27681049), [29044140](https://stackoverflow.com/questions/29044140)) | 1 radar for the week field | |
| Copy and paste, undo, scroll, a week numbers column, presets, plain words | 0 | None about the Mac date picker. Complaints exist about web pickers that block typing or pasting (S). | These come only from the pattern of other controls and apps. |

Hacker News has no story and no comment that names `NSDatePicker`. Its large threads are about web
and iOS pickers. The largest, with 565 points, is about the iOS picker in Safari, where people
could not find how to change the year
([gist](https://gist.github.com/RobertAKARobin/850a408e04d5414e67d308a2b5847378), Q).

The people who complain are developers in almost every case. Users reach these places only
through a developer: «my users are getting stuck». No source from a designer was found.

## Ranked capabilities

The order weighs the evidence first, then the fit, then the size. «Native» means the native macOS
date picker. The fit column uses the rule of [`product.md`](../product.md#what-it-will-never-do):

- **Parity**: the native macOS control or another native value already promises it.
- **iOS extension**: the iOS date controls offer it, so it may enter, off by default.
- **Exception**: neither offers it, so the owner must name an exception. It can only be off by default.

| # | Capability | Who asks | Evidence | Native has it | We have it | Fit | Size |
| ---: | :--- | :--- | :--- | :--- | :--- | :--- | :---: |
| 1 | An empty text field for the optional date, cleared with Delete | Developers, for 18 years | Strong | No | In the month only (C) | iOS extension | M |
| 2 | A display format for the field: leading zeros, a weekday, the year alone, 12 or 24 hours | Developers | Strong | No: `formatter` is ignored | No | Exception | M |
| 3 | SwiftUI modifiers for the bezel and the background | SwiftUI developers | Strong | AppKit yes, SwiftUI no | AppKit yes, SwiftUI no (C) | Parity with AppKit | S |
| 4 | `tint` for the selection color | Developers | Medium | Partly | Not found (C) | Parity: `product.md` lists `tint` | S |
| 5 | The selected segment, read and set by code | Developers | Medium | No | No | Exception | S |
| 6 | Mac gestures for the extensions: Command-click for several days, Delete to clear | No one yet: it is the platform's rule | Pattern only | Not applicable | No (C) | iOS extension, in its Mac form | S |
| 7 | Seconds in the SwiftUI form | One writer, and the API gap | Weak | AppKit yes, SwiftUI no | AppKit yes, SwiftUI no (C) | Parity with AppKit | S |
| 8 | A slower typing timer, or none | Developers, for their users | Medium | No: about 1 second | No | Exception | S |
| 9 | Shift for a larger step in the field | One report, and the HIG's advice for steppers | Weak | No | No | Exception | S |
| 10 | The graphical style follows the control size | Developers | Weak | No: one size | No (C) | Parity: `product.md` lists `controlSize` | M |
| 11 | A column of week numbers | One radar, Calendar, every web picker | Weak for demand, strong as a pattern | No | No | Exception | S |
| 12 | Copy and paste of the date, and a context menu that holds them | No one found. The HIG asks for paste. | Pattern only | No | No | Exception | M |
| 13 | Scroll or swipe to change the month | No one found | Pattern only | No | No | iOS extension, if the swipe of `UICalendarView` counts (I) | S |
| 14 | A «today» that selects today, and other presets | Two questions. Reminders and web pickers. | Weak | No | No | Exception | S |
| 15 | Seconds in the countdown | One question | Weak | No | No | Exception: iOS stops at minutes | S |
| 16 | Undo | No one found | None | No | No | Exception | S |
| 17 | Dates in plain words | No one found for a control. Reminders, Things. | Pattern only | No | No | Exception | L |
| 18 | A time zone choice | No one found. Calendar, Reminders. | None | The flag exists and draws nothing | No | Parity: keep the flag and draw nothing | L |
| 19 | A placeholder and an error state | No one found. Web pickers. | None | No | No | Exception | S |

Already built, and confirmed by the evidence: the month and year jump, unavailable days, marks on
days, several days, and the minute interval. Each has at least one question that asks for it.

Recommendations of this note, for the owner to accept or refuse:

- **Rows 1, 3, 4, 6, 7 and 10** complete what `product.md` already promises. They need no exception.
- **Rows 2 and 5** have the most evidence among the exceptions. Both are parameters with a
  default that changes nothing.
- **Rows 8, 9, 11, 12 and 13** are small and off by default. The evidence is weak, so they can wait.
- **Rows 14 to 19** should stay out. An app adds a «Today» button, undo, a time zone menu or a
  text parser around the control with little code. A placeholder is part of row 1. The native
  control never holds an invalid date, so an error state has nothing to show.

## Not verified

- The Apple forum threads [760164](https://developer.apple.com/forums/thread/760164),
  [776924](https://developer.apple.com/forums/thread/776924),
  [675191](https://developer.apple.com/forums/thread/675191),
  [783146](https://developer.apple.com/forums/thread/783146) and
  [749156](https://developer.apple.com/forums/thread/749156). The site refused the requests. They
  appear to report low contrast and defects of the SwiftUI picker, and are not counted.
- The cocoa-dev threads about an empty picker, and the Apple Support Community threads. They are
  counted as leads only.
- Reddit and Mastodon. The searches returned no thread about the Mac date picker.
- Real scrolling and a real secondary click on the native control. The scroll event was made in
  code, and the context menu was not probed.
- Whether `UICalendarView` changes the month with a swipe. No iOS runtime is installed.
- Notion and Linear. Their help pages did not confirm the options of their date pickers.
- The criteria row of Finder search, the timer of the Clock app on the Mac, and how lists select
  with Command-click. These come from memory.
- The questions that were sorted by title and not opened: all but 37.
- The package rows marked C. They come from a text search of sources that another change was editing.
