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
- [Second pass: counts by source](#second-pass-counts-by-source)
- [Third pass: threads read in full](#third-pass-threads-read-in-full)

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

## Second pass: counts by source

Added on 2026-12-08. The first pass counted from 37 opened questions and could not read the
Apple forums or the cocoa-dev list. This pass reads every source it could reach and counts again.
Where the two passes differ, this section is the one to trust.

One unit is one distinct thread, question, report or issue. A thread with 30 messages counts once.
An item that asks for two capabilities counts in both rows, so the rows add up to more than the
items. The Feedback report behind forum thread 720466 counts once.

### Counts

The letters are the ones of the request for this pass. Rows without a letter are topics that
appear three times or more and had no letter. «Views» adds Stack Overflow and Apple forum view
counts; the other sources give none.

| # | Capability | Stack Overflow | Apple forums | cocoa-dev | Radar and Feedback | GitHub | Other | Total | Views | Years | Kind of ask |
| ---: | :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | :--- | :--- |
| 1 | B. Display format of the field: leading zeros, a weekday, the year alone, 12 or 24 hours, the era | 7 | 2 | 5 | 3 | 1 | 1 | 19 | 7.5k | 2009 to 2025 | Missing feature. At least five items say that a formatter does nothing. |
| 2 | C. Bezel, border, background, colors and font | 12 | 3 | 1 | 0 | 2 | 0 | 18 | 5.5k, and 14k in one forum thread that is mostly about iOS | 2009 to 2026 | Missing feature in SwiftUI. In AppKit, the highlight color and a clipped digit. |
| 3 | The action or a change notification: sent twice, not sent on Return, no delegate found | 13 | 0 | 0 | 1 | 2 | 0 | 16 | 17.2k | 2009 to 2021 | How-to questions and one defect: the graphical style sends the action on mouse down and on mouse up. |
| 4 | D. The selected segment, first responder and focus | 11 | 1 | 1 | 0 | 1 | 1 | 15 | 4.7k | 2011 to 2026 | Missing feature or how-to (10) and defects (5): focus returns to the day, Tab does not leave the field. |
| 5 | R. A field that opens a calendar in a popover | 10 | 2 | 2 | 0 | 1 | 0 | 15 | 9.9k | 2008 to 2026 | Missing feature until macOS 10.15.4 added `presentsCalendarOverlay`. Since then, one defect: Esc leaves the window deaf. |
| 6 | The time zone confuses | 9 | 0 | 2 | 0 | 1 | 0 | 12 | 4.6k | 2009 to 2026 | Confusion. No one asks for a time zone picker. |
| 7 | The picker inside a table, a menu or a collection view | 6 | 2 | 2 | 0 | 1 | 0 | 11 | 7.7k | 2006 to 2023 | Defect: the picker does not take clicks or keys there. |
| 8 | A. Empty, nil or optional date | 4 | 1 | 1 | 0 | 3 | 0 | 9 | 2.9k | 2009 to 2026 | Missing feature, every time. |
| 9 | K. Range selection | 6 | 2 | 0 | 0 | 0 | 0 | 8 | 4.6k | 2008 to 2022 | How to read the range, bind it and turn it on. Two ask how to build a start and end picker. |
| 10 | «Today»: a default of now, a key or a button for today | 7 | 1 | 0 | 0 | 0 | 0 | 8 | 18.3k | 2012 to 2020 | How-to (4) and missing feature (4). One how-to has 8k views. |
| 11 | Cocoa bindings and key-value observing | 7 | 0 | 1 | 0 | 0 | 0 | 8 | 4.5k | 2008 to 2019 | How-to and defects. Old AppKit only. |
| 12 | Another look, or a wish for another calendar control | 6 | 1 | 0 | 0 | 0 | 1 | 8 | 4.9k | 2009 to 2021 | Complaint about the look. |
| 13 | A duration or time interval field | 5 | 2 | 0 | 0 | 0 | 0 | 7 | 5.0k | 2011 to 2020 | Missing feature: hours, minutes and seconds with no AM or PM. |
| 14 | A crash or a hang of the SwiftUI picker on macOS | 3 | 2 | 0 | 0 | 1 | 0 | 6 | 2.4k | 2021 to 2026 | Defect. |
| 15 | S. Localization, calendars, first weekday | 1 | 1 | 1 | 0 | 2 | 1 | 6 | 2.3k | 2005 to 2026 | Mixed: another calendar, the era, the system's region formats. |
| 16 | Q. Accessibility and VoiceOver | 1 | 2 | 0 | 0 | 2 | 0 | 5 | 1.6k | 2013 to 2026 | Defect: the graphical style gives UI tests no child element; low contrast; arrow keys only beep. |
| 17 | I. Typing and the timer of a pending digit | 3 | 1 | 1 | 0 | 0 | 0 | 5 | 2.1k | 2007 to 2021 | Defect: the digit becomes final after about 1 second; «22» typed in the hour fails. |
| 18 | F. Size of the graphical calendar | 1 | 2 | 0 | 0 | 0 | 1 | 4 | 1.3k | 2015 to 2021 | Missing feature. None of the four got a working answer. |
| 19 | J. Larger steps | 1 | 1 | 0 | 1 | 0 | 0 | 3 | 2.4k | 2013 to 2024 | Missing feature: a custom step, a minute interval in SwiftUI, Shift for 10 minutes. |
| 20 | N. Marks or colors on days | 2 | 0 | 1 | 0 | 0 | 0 | 3 | 0.5k | 2010 to 2016 | Missing feature. |
| 21 | P. Clock face and time entry | 1 | 1 | 0 | 0 | 1 | 0 | 3 | 2.6k | 2011 to 2026 | Missing feature: no AM or PM field, typed times in place of a list. No one names the clock face. |
| 22 | The stepper wraps a part and does not carry to the next one | 3 | 0 | 0 | 0 | 0 | 0 | 3 | 1.1k | 2013 to 2014 | Complaint about native behavior. |
| 23 | `UIDatePicker` on Mac Catalyst | 3 | 0 | 0 | 0 | 0 | 0 | 3 | 3.6k | 2019 to 2023 | Defect: not shown, or the value is saved only on Return. |
| 24 | E. Seconds in SwiftUI's picker on macOS | 0 | 0 | 0 | 0 | 0 | 2 | 2 | none given | 2024 to 2026 | Complaint, by one writer in two articles. |
| 25 | L. Unavailable or disabled dates | 1 | 1 | 0 | 0 | 0 | 0 | 2 | 0.3k | 2011 to 2025 | Missing feature (1) and a defect at the limits (1). |
| 26 | M. Several dates | 2 | 0 | 0 | 0 | 0 | 0 | 2 | 0.6k | 2014 | Missing feature. |
| 27 | O. Month and year jump | 1 | 1 | 0 | 0 | 0 | 0 | 2 | 1.3k | 2015 to 2020 | Missing feature. |
| 28 | G. Week numbers | 0 | 0 | 0 | 1 | 0 | 0 | 1 | none given | 2018 | Missing feature: a week and year element in the field, not a column in the calendar. |
| 29 | H. Copy, paste, cut and a context menu | 1 | 0 | 0 | 0 | 0 | 0 | 1 | 0.1k | 2015 | Defect: a context menu set on the control never opens. No one asks for copy or paste. |

Not in the totals:

- **SwiftUI questions about any platform.** 148 more Stack Overflow questions are tagged `swiftui`
  and `datepicker` and do not name the Mac. Most are about iOS. Sorted by title alone: C 19
  (the largest has 24k views), B 16, the popover and how to close it 13, L 10, F 8, S 3, E 2, I 2,
  J 2, M 2, A 1 (5.3k views), K 1, N 1. The same order as on the Mac: format and styling lead.
- **Week numbers in a Mac calendar app.** [Calendr](https://github.com/pakerwreah/Calendr), a
  menu bar calendar with 2,477 stars, has two issues about its week numbers (208, 566). They show
  that Mac users use week numbers in a calendar. They do not ask for them in a picker.
- **A range picker for the Mac exists.** [MrMage/DateRangePicker](https://github.com/MrMage/DateRangePicker)
  has 130 stars, the most of any Mac date picker library found.
- **Hacker News.** No story and no comment names `NSDatePicker`. Of about 180 comments that match «Mac
  date picker» or «macOS date picker», three concern a native Mac picker. Two are counted (D, S).

### The strongest links

| Capability | Links |
| :--- | :--- |
| B | [7785331](https://stackoverflow.com/questions/7785331) (leading zeros, 1.0k views), cocoa-dev [2010](https://www.mail-archive.com/cocoa-dev%40lists.apple.com/msg51267.html) and [2020](https://www.mail-archive.com/cocoa-dev%40lists.apple.com/msg109390.html) (24 hours; a formatter does nothing), [FB9838040](https://github.com/feedback-assistant/reports/issues/271) (leading zeros in SwiftUI) |
| C | [70998895](https://stackoverflow.com/questions/70998895) (1.5k views, score 5), [774116](https://developer.apple.com/forums/thread/774116) (Apple: «You can't customize the built-in style»), [61032892](https://stackoverflow.com/questions/61032892) (selection color in SwiftUI) |
| Action | [5305423](https://stackoverflow.com/questions/5305423) (6.1k views), [6120895](https://stackoverflow.com/questions/6120895) (sent twice, 2.0k views), [10590447](https://stackoverflow.com/questions/10590447) (not sent on Return) |
| D | [60541294](https://stackoverflow.com/questions/60541294) (SwiftUI on macOS returns to the day, 1.0k views), [39330864](https://stackoverflow.com/questions/39330864) (read and set the segment), [79068849](https://stackoverflow.com/questions/79068849) (start on the time, 2024) |
| R | [21253895](https://stackoverflow.com/questions/21253895) (2.3k views), [720466](https://developer.apple.com/forums/thread/720466) (Esc, FB11812450, 1k views), [13156716](https://stackoverflow.com/questions/13156716) |
| A | [5487479](https://stackoverflow.com/questions/5487479) (1.9k views), cocoa-dev [2014](https://www.mail-archive.com/cocoa-dev%40lists.apple.com/msg94101.html), [dotnet/maui 32266](https://github.com/dotnet/maui/issues/32266) |
| K | [14089670](https://stackoverflow.com/questions/14089670) (1.1k views), [45792576](https://stackoverflow.com/questions/45792576), [355486](https://stackoverflow.com/questions/355486) |
| Table or menu | [39944383](https://stackoverflow.com/questions/39944383) (score 9), [728711](https://developer.apple.com/forums/thread/728711), [16751633](https://stackoverflow.com/questions/16751633) |
| Duration | [10229543](https://stackoverflow.com/questions/10229543), [84267](https://developer.apple.com/forums/thread/84267), [57886257](https://stackoverflow.com/questions/57886257) |
| Q | [744714](https://developer.apple.com/forums/thread/744714) (1.1k views, two Apple replies), [776924](https://developer.apple.com/forums/thread/776924), [18550457](https://stackoverflow.com/questions/18550457) |
| I | [23681808](https://stackoverflow.com/questions/23681808), [27888892](https://stackoverflow.com/questions/27888892), cocoa-dev [2007](https://web.archive.org/web/2015/https://lists.apple.com/archives/Cocoa-dev/2007/Mar/msg00898.html) |
| F | [27372](https://developer.apple.com/forums/thread/27372) (689 views), [673088](https://developer.apple.com/forums/thread/673088) (also [66093002](https://stackoverflow.com/questions/66093002)), a Reddit thread of 2021 in r/SwiftUI, «How do I resize a graphical datepicker SwiftUI view? (MacOS, Big Sur)» |
| J | [15948943](https://stackoverflow.com/questions/15948943), [651225](https://developer.apple.com/forums/thread/651225) (1.8k views), [FB13092620](https://github.com/feedback-assistant/reports/issues/489) |
| E | The Eclectic Light Company, [2024](https://eclecticlight.co/2024/07/21/last-week-on-my-mac-picking-dates-and-times/) and [2026](https://eclecticlight.co/2026/02/01/last-week-on-my-mac-seconds-out/) |
| G | [Radar 41719568](https://github.com/lionheart/openradar-mirror/issues/20070) |
| N | [39994023](https://stackoverflow.com/questions/39994023) (score 4), [34153902](https://stackoverflow.com/questions/34153902), cocoa-dev [2010](https://www.mail-archive.com/cocoa-dev%40lists.apple.com/msg54988.html) (a dot on the days with events) |
| O | [29606713](https://stackoverflow.com/questions/29606713), [134049](https://developer.apple.com/forums/thread/134049) (a key for today, and dates years away) |
| S | [44148030](https://stackoverflow.com/questions/44148030), [703813](https://developer.apple.com/forums/thread/703813) (listing only), a comment on [Hacker News](https://news.ycombinator.com/item?id=42614359) |
| «Today» | [11081279](https://stackoverflow.com/questions/11081279), [13754288](https://stackoverflow.com/questions/13754288), [134049](https://developer.apple.com/forums/thread/134049) |

### Method

| Source | How | What was read |
| :--- | :--- | :--- |
| Stack Overflow | The public API, no key. Tags `nsdatepicker`; `datepicker` with `macos`; `datepicker` with `cocoa`; `swiftui` with `datepicker`; `swiftui`, `datepicker` and `macos`. Searches `NSDatePicker`, `NSDatePickerCell`, `DatePicker` and «date picker» in the tags `macos`, `cocoa`, `appkit`, `swiftui` with `macos`, and `mac-catalyst`. All pages. | 385 distinct questions, with bodies. About 215 name the Mac; each was read, title and start of body, and 113 went into a row of the table. The 148 SwiftUI questions about any platform were sorted by title. No request failed. |
| Apple Developer Forums | The site's own search, one page at a time: `NSDatePicker` (22 results, both pages), `DatePicker macOS` (2 pages), `datePickerStyle`, `date picker AppKit`, `UIDatePicker Catalyst`, `DatePicker SwiftUI Mac` (first page each). Two web searches limited to the site. | 8 result pages, about 95 distinct titles with view counts. 23 threads opened and read. 17 are about the Mac or name no platform and are counted; 6 are about iOS or off the subject. 10 more are counted from the listing alone. 7 of 38 requests returned HTTP 429; each was read on a later try. `curl` gets a page for bots, so only the fetch tool worked. The search matches loosely: «DatePicker macOS» reports 46,888 results and most are not about a date picker. |
| cocoa-dev | The search of mail-archive.com for `NSDatePicker`, all 12 pages: 114 messages in 37 threads, from 2008 to 2025. Older messages through the Wayback Machine. | 37 subjects read; 10 first messages opened; 5 messages of 2005 to 2007 opened. 18 threads concern the picker. `lists.apple.com` returned 502 for every message. cocoabuilder returned 404. macosx-dev has no archive there. |
| Radar and Feedback | GitHub's issue search in `lionheart/openradar-mirror` and `feedback-assistant/reports`. | 4 radars and 2 Feedback reports about the Mac picker. Open Radar's own search no longer works. |
| GitHub | The issue search: `NSDatePicker` (228 results, first 100 read), «macOS DatePicker» in titles, and one query for each of seconds, week numbers, optional dates, size and VoiceOver. The issues of 8 Mac date picker libraries. | Titles only. 18 items counted. Most results of 2026 are pull requests of unrelated apps and are not counted. |
| Hacker News | The Algolia API: 4 queries, stories and comments. | About 180 comments matched; 3 concern a native Mac picker. |
| Reddit | The site refuses automated search: 302 to a login, then 403. An archive API (pullpush.io) answered for `NSDatePicker` and three other queries in r/swift, r/SwiftUI, r/macosprogramming and r/iOSProgramming. | 11 items; 2 threads concern the Mac picker (B in 2015, F in 2021). 2 of 22 archive requests timed out. The coverage is partial. |
| Swift Forums | The site's search API, 2 queries. | No result. |
| Mastodon | The tag timeline of one server. Text search needs a login. | 1 post, a link to the 2026 article about seconds. |
| Blogs | Two web searches. | The Eclectic Light Company only. |

The full list of links that could not be read is in `.scratch/research-gaps/unreachable-links.md`,
which Git ignores.

Limits of the count:

- Stack Overflow weighs most, because it is the one source read in full. The numbers measure
  how often developers got stuck, which is not the same as how much users want a capability.
- One reader sorted every item, once. A different reader would move some items between rows.
- GitHub items were counted from titles. Ten forum threads were counted from the search listing.
- Views are a weak measure: a how-to question of 2012 gathers more views than a feature request.

### Corrections to the first pass

1. **The display format stays first**, with 19 items in place of 8. The evidence is stronger than
   the first pass said, and it covers 2009 to 2025.
2. **Styling is second, not third and fourth.** The first pass split it into the SwiftUI bezel (5)
   and the selection color (4). Together they have 18 items.
3. **The empty value is eighth by count, with 9 items.** The first pass called it the most
   repeated request for a capability and ranked it first. It is still the cleanest request: every
   one of the 9 asks for a missing feature, from 2009 to 2026. But four topics have more items.
4. **The cocoa-dev threads of 2006 and 2007 are not about an empty picker.** The first pass
   counted three such threads from a search. The two that could be read are about a leak and
   about typing. One thread about nil exists, from 2014.
5. **The selected segment and focus rise from 4 items to 15.** Five of them are defects of the
   native control that a replacement must not copy: SwiftUI on macOS returns to the day after
   each edit, and Tab does not leave the field.
6. **A field that opens a calendar has 15 items, and the first pass did not count it.** Most
   date from before `presentsCalendarOverlay`. The package must keep that overlay, and Esc must
   leave the window usable.
7. **Five topics are new**: the action sent twice or not on Return (16), the picker in a table
   or a menu (11, where the first pass had 4), «today» (8, where it had 2), range selection (8)
   and a duration field (7, where it had 1). The first two are test cases, not capabilities.
8. **The month and year jump has 2 items.** The first pass said it had the strongest evidence
   of the six extensions. Marks on days have 3, a larger step 3, several days 2, unavailable days 2.
9. **Seconds in SwiftUI still have no question.** The evidence is two articles by one writer.
10. **Week numbers have 1 item, and copy and paste have none**, as in the first pass.
11. **The five forum threads that the first pass could not read** are about iOS (3) or name no
    platform (2). One is counted, under accessibility.

For the six open items of the ranked table, the counts suggest:

| Row of the ranked table | Count | Suggestion |
| :--- | ---: | :--- |
| 5. The selected segment, read and set by code | 15 | Before the first release. |
| 7. Seconds in the SwiftUI form | 2 | Before the first release: the count is weak, but it is parity with AppKit and small. |
| 10. The graphical style follows the control size | 4 | After the first release. |
| 8. A slower typing timer, or none | 5 | After the first release. |
| 11. A column of week numbers | 1 | Only on request. |
| 9. Shift for a larger step in the field | 1 for Shift, 3 for any larger step | Only on request. |

## Third pass: threads read in full

Added on 2026-12-08. The second pass counted ten Apple forum threads from the search listing
alone, and two cocoa-dev threads from their subjects. This pass read each one in full: the
question and every reply. Where this section and the second pass differ, this section is the one
to trust.

A thread that names no platform stays counted, as in the second pass. A thread leaves its row when
the asker's own words or code name an API that the Mac does not have.

| Thread | Platform | What is asked | Kind | Apple reply | Letter | Effect on the count |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| [756212](https://developer.apple.com/forums/thread/756212) (2024, 1.4k views, 4 replies) | Not stated. The asker says the code is UIKit, so it is `UIDatePicker`. | A 12 or 24 hour format set by the app and not by the device. A locale does it, but then the Japanese calendar shows «6» in place of «Reiwa 6». | Missing feature, and a defect of the workaround | None | B, on iOS | B goes down by 1. |
| [763728](https://developer.apple.com/forums/thread/763728) (2024, 735 views, 2 replies) | Not stated. SwiftUI. | The color of the dark text, and the size of the arrows of the graphical style. | Missing feature | Two, by a DTS engineer, one accepted: choose a built-in style or write a `DatePickerStyle`. Neither says how to change the color or the arrows. | C | Stays. |
| [651686](https://developer.apple.com/forums/thread/651686) (2020, 1k views, 1 reply) | Not stated. SwiftUI; the asker compares it with `UIDatePicker`. | A countdown mode, to ask for a duration such as 2 hours 30 minutes. | Missing feature | None. The one reply is «That would be awesome». | A duration | Stays. |
| [704888](https://developer.apple.com/forums/thread/704888) (2022, 670 views, 1 reply) | Not stated. SwiftUI. | How to build a picker for a start date and an end date. | How-to | None. The reply shows two pickers. | K | Stays. |
| [674366](https://developer.apple.com/forums/thread/674366) (2021, 849 views, 2 replies) | Not stated. The accepted reply names `UIDatePicker`. | A check-in and check-out picker that highlights the days between. | Missing feature | None. The accepted reply says that the control cannot do it. | K | Stays. |
| [703813](https://developer.apple.com/forums/thread/703813) (2022, 1.8k views, 1 reply) | Not stated. The code uses the wheel style, which macOS does not have. | How to show another calendar, such as the Hebrew one, without a locale. | How-to, answered: the `calendar` environment value | None | S, on iOS | S goes down by 1. |
| [677478](https://developer.apple.com/forums/thread/677478) (2021, 1.1k views, no reply) | iPad and Mac Catalyst. UIKit. | How to block a hardware keyboard, so that the date comes only from the `UIDatePicker` of a text field. | How-to | None | None: it is the Catalyst row, not I | I goes down by 1. «`UIDatePicker` on Mac Catalyst» goes up by 1. |
| [123844](https://developer.apple.com/forums/thread/123844) (2019, 783 views, 8 replies) | macOS 10.14. AppKit. | A text and stepper picker set as the view of a status item's menu item. The selected field has no highlight when the app runs from Finder; it has one when it runs from Xcode. | Defect, not solved | None | None: the picker in a menu | Stays. |
| [730517](https://developer.apple.com/forums/thread/730517) (2023, 1.2k views, 1 reply) | macOS. AppKit. | A crash at `bind(_:to:withKeyPath:options:)` on a clock and calendar picker, after a port from Objective-C to Swift. | How-to, solved by the asker: the bound property needs `@objc dynamic` | None | None: Cocoa bindings | «A crash of the SwiftUI picker» goes down by 1. «Cocoa bindings» goes up by 1. |
| [722450](https://developer.apple.com/forums/thread/722450) (2022, 848 views, no reply) | macOS 13.1. AppKit. | A graphical picker in an `NSPopover`. Since Xcode 14, AppKit logs that the picker is first responder of another window when the popover closes, and the app crashes. | Defect | None | R | «A crash of the SwiftUI picker» goes down by 1. R goes up by 1. |
| cocoa-dev, [January 2009](https://www.mail-archive.com/cocoa-dev%40lists.apple.com/msg26796.html), «How can I change the time format for NSDatePicker?» | Mac OS X. AppKit. | An app's own time format. The picker follows the system's region, and a formatter bound in Interface Builder does nothing. | Missing feature | None. The archive holds one message and no reply; the second pass wrote 5 messages. | B | Stays, if the second pass counted it under B. That pass did not record it. |
| cocoa-dev, [December 2008](https://www.mail-archive.com/cocoa-dev%40lists.apple.com/msg23758.html), «Sizing NSDatePicker to reflect chosen date format in System Prefs» | Mac OS X. AppKit. | The field does not grow when the system's short date format changes. `sizeToFit` does not help, and a month name is cut. | Defect | None. One message, no reply. | B, and the width of the field | Stays, on the same condition. |

Corrected totals. The rows not listed keep the totals of the second pass.

| Capability | Apple forums | Total | Reason |
| :--- | ---: | ---: | :--- |
| B. Display format of the field | 2 to 1 | 19 to 18 | 756212 is about `UIDatePicker`. |
| R. A field that opens a calendar in a popover | 2 to 3 | 15 to 16 | 722450 comes in. |
| Cocoa bindings and key-value observing | 0 to 1 | 8 to 9 | 730517 comes in. |
| S. Localization, calendars, first weekday | 1 to 0 | 6 to 5 | 703813 uses a style of iOS. |
| I. Typing and the timer of a pending digit | 1 to 0 | 5 to 4 | 677478 asks how to block typing on Catalyst. |
| A crash or a hang of the SwiftUI picker on macOS | 2 to 0 | 6 to 4 | Both threads are AppKit: a bindings mistake and a popover defect. |
| `UIDatePicker` on Mac Catalyst | 0 to 1 | 3 to 4 | 677478 comes in. |

What changes in the reading:

- **B and C now tie at 18.** The display format no longer leads alone.
- **R has 16 items**, as many as the action row and one more than D. Its defects are now two:
  Esc leaves the window deaf, and a picker in a popover is still first responder when the popover
  closes.
- **The typing timer has 4 items**, not 5, in the last table of the second pass. Its suggestion stays.
- **No Apple engineer answers in nine of the ten forum threads.** The one who answers (763728)
  repeats the answer of thread 774116: use a built-in style or write your own.
- Six of the ten threads name no platform. Four of them (651686, 674366, 704888, 763728) stay
  counted by the rule above, though two of them (651686, 674366) name `UIDatePicker`.

Not read in this pass:

- **Apple Support Community.** `https://discussions.apple.com/search?q=NSDatePicker` and the search
  for «date picker» with «Mac app» both answer 301 to the home page of `support.apple.com`. No
  thread was read.
- **Replies to the two cocoa-dev threads on `lists.apple.com`.** The fetch tool cannot reach the
  Wayback Machine. The search of mail-archive.com lists one message for each thread.

Method: the fetch tool, one request at a time to the Apple forums, 45 seconds or more apart.
6 of 16 requests returned HTTP 429. Each thread was read on a later try; 703813 took four.

## Fourth pass: bodies read, Reddit archive, Mastodon

Added on 2026-12-08. The second pass sorted the SwiftUI questions and the GitHub issues by title.
This pass reads their bodies. It also reads the Reddit archive and five Mastodon servers.
It does not read the Apple forums. The units and the capability letters are the ones of the second pass.

### What was read

| Source | Read | Kept | Dropped |
| :--- | ---: | ---: | :--- |
| Stack Overflow, SwiftUI `DatePicker` on any platform | 374 questions, title and body | 79 | 102 are about iOS only. 184 are not about the control. 9 state the Mac and are in the second pass. |
| GitHub issues and discussions | 534 issues and 7 discussions, title and body | 32 | 509 name the picker only, or concern a web picker or the port of a framework. |
| Reddit, through the PullPush archive | 9 items from 21 answered requests: 4 posts and 5 comments | 0 new | 8 only name the picker. 1 is the thread of 2015 about the format, already counted under B. The archive refused the other 49 requests. |
| Mastodon, five servers | About 590 posts: 20 with the tags `NSDatePicker` or `DatePicker`, about 570 with `AppKit` | 0 new | 19 are about web pickers or iOS. No `AppKit` post names a date picker. 1 is the article about seconds, already counted under E. |

How each source was read:

- **Stack Overflow.** The public API with `filter=withbody`: 151 questions with the tags `swiftui`
  and `datepicker`, and 377 results of the search «DatePicker SwiftUI». Together they are 374
  distinct questions. That is more than the 148 of the second pass, because the search adds 223.
- **What «kept» means there.** None of the 79 states the Mac. Each asks for something that
  SwiftUI lacks on macOS in the same way. They show demand among SwiftUI developers, most of them
  on iOS. The final table keeps them in a separate column.
- **What «iOS only» means there.** The wheel style, the compact style and its popover, the
  keyboard, sheets, and defects of one iOS version. The largest dropped question has 19.8k views
  ([65797437](https://stackoverflow.com/questions/65797437), a button that opens the iOS popover).
- **GitHub.** `gh search issues "NSDatePicker"` in both sort orders, nine more queries through the
  search API, and the trackers of DateRangePicker, ExpandingDatePicker and NMDatePicker. Two
  searches for discussions gave 7 release notes. Issues of this project's owner are excluded.
- **Mastodon.** The public tag timelines of mastodon.social, mastodon.online, iosdev.space,
  indieweb.social and hachyderm.io. The `AppKit` timelines were read to their end.
- **Reddit.** The archive holds posts up to 2026-10-13. The site itself refuses automated search.

Three results of the title sort did not survive the reading of the bodies:

1. **Size of the graphical calendar (F): 8 by title, 0 kept.** The questions about size are
   about iOS: the wheel, a sheet that changes height, or padding. The largest has 16.7k views
   ([60137739](https://stackoverflow.com/questions/60137739)) and dates from before the graphical style.
2. **The popover and how to close it: 13 by title, 0 kept.** The compact style of iOS opens that
   popover. SwiftUI on macOS has no such style.
3. **Unavailable dates (L): 10 by title, 6 kept.** The others only ask how to set a minimum
   or a maximum date, which the range parameter does.

One result is new. **Seconds (E) have two questions**, both from iOS developers:
[66601955](https://stackoverflow.com/questions/66601955) and
[60960160](https://stackoverflow.com/questions/60960160). The macOS SDK on this Mac marks
`hourMinuteAndSecond` as unavailable on macOS and on iOS, so the gap is the same.

### Count changes

| Capability | Second pass | Third pass, change | GitHub, by title | GitHub, by body | Reddit archive | SwiftUI questions with the same gap | Change |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| C. Bezel, border, background, colors and font | 18 | +0 | 2 | 3 | 0 | 20 | +21 |
| B. Display format of the field | 19 | -1 | 1 | 3 | 0 | 15 | +16 |
| A. Empty, nil or optional date | 9 | +0 | 3 | 3 | 0 | 7 | +7 |
| L. Unavailable or disabled dates | 2 | +0 | 0 | 1 | 0 | 6 | +7 |
| The action or a change notification | 16 | +0 | 2 | 2 | 0 | 6 | +6 |
| The time zone confuses | 12 | +0 | 1 | 2 | 0 | 5 | +6 |
| Another look, or a wish for another calendar control | 8 | +0 | 0 | 4 | 0 | 2 | +6 |
| A duration or time interval field | 7 | +0 | 0 | 1 | 0 | 5 | +6 |
| J. Larger steps | 3 | +0 | 0 | 0 | 0 | 4 | +4 |
| `UIDatePicker` on Mac Catalyst | 3 | +1 | 0 | 3 | 0 | 0 | +4 |
| D. The selected segment, first responder and focus | 15 | +0 | 1 | 3 | 0 | 1 | +3 |
| K. Range selection | 8 | +0 | 0 | 1 | 0 | 2 | +3 |
| «Today»: a default of now, a key or a button for today | 8 | +0 | 0 | 2 | 0 | 1 | +3 |
| S. Localization, calendars, first weekday | 6 | -1 | 2 | 2 | 0 | 4 | +3 |
| F. Size of the graphical calendar | 4 | +0 | 0 | 2 | 0 | 0 | +2 |
| E. Seconds in SwiftUI's picker | 2 | +0 | 0 | 0 | 0 | 2 | +2 |
| R. A field that opens a calendar in a popover | 15 | +1 | 1 | 1 | 0 | 0 | +1 |
| The picker inside a table, a menu or a collection view | 11 | +0 | 1 | 1 | 0 | 1 | +1 |
| Cocoa bindings and key-value observing | 8 | +1 | 0 | 0 | 0 | 0 | +1 |
| M. Several dates | 2 | +0 | 0 | 1 | 0 | 0 | +1 |
| H. Copy, paste, cut and a context menu | 1 | +0 | 0 | 1 | 0 | 0 | +1 |
| I. Typing and the timer of a pending digit | 5 | -1 | 0 | 0 | 0 | 0 | -1 |
| A crash or a hang of the SwiftUI picker on macOS | 6 | -2 | 1 | 1 | 0 | 0 | -2 |

### Final totals

The totals include the corrections of the third pass. «Items that state the Mac» is the second
pass, the third pass, the GitHub count by body and the Reddit archive. The table is sorted by the
total, then by the items that state the Mac.

| # | Capability | Items that state the Mac | SwiftUI questions with the same gap | Total | Score and views of the SwiftUI questions |
| ---: | :--- | ---: | ---: | ---: | :--- |
| 1 | C. Bezel, border, background, colors and font | 19 | 20 | 39 | score 72, 69.9k views |
| 2 | B. Display format of the field | 20 | 15 | 35 | score 41, 46.2k views |
| 3 | The action or a change notification | 16 | 6 | 22 | score 25, 25.0k views |
| 4 | D. The selected segment, first responder and focus | 17 | 1 | 18 | score 5, 0.8k views |
| 5 | The time zone confuses | 13 | 5 | 18 | score 15, 8.2k views |
| 6 | R. A field that opens a calendar in a popover | 16 | 0 | 16 | none |
| 7 | A. Empty, nil or optional date | 9 | 7 | 16 | score 36, 23.7k views |
| 8 | Another look, or a wish for another calendar control | 12 | 2 | 14 | score 2, 2.9k views |
| 9 | A duration or time interval field | 8 | 5 | 13 | score 24, 11.1k views |
| 10 | The picker inside a table, a menu or a collection view | 11 | 1 | 12 | score 2, 1.3k views |
| 11 | «Today»: a default of now, a key or a button for today | 10 | 1 | 11 | score 0, 1.9k views |
| 12 | K. Range selection | 9 | 2 | 11 | score 3, 1.6k views |
| 13 | Cocoa bindings and key-value observing | 9 | 0 | 9 | none |
| 14 | S. Localization, calendars, first weekday | 5 | 4 | 9 | score 13, 12.0k views |
| 15 | L. Unavailable or disabled dates | 3 | 6 | 9 | score 13, 6.2k views |
| 16 | `UIDatePicker` on Mac Catalyst | 7 | 0 | 7 | none |
| 17 | J. Larger steps | 3 | 4 | 7 | score 23, 14.7k views |
| 18 | F. Size of the graphical calendar | 6 | 0 | 6 | none |
| 19 | Q. Accessibility and VoiceOver | 5 | 0 | 5 | none |
| 20 | A crash or a hang of the SwiftUI picker on macOS | 4 | 0 | 4 | none |
| 21 | I. Typing and the timer of a pending digit | 4 | 0 | 4 | none |
| 22 | E. Seconds in SwiftUI's picker | 2 | 2 | 4 | score 10, 5.8k views |
| 23 | N. Marks or colors on days | 3 | 0 | 3 | none |
| 24 | P. Clock face and time entry | 3 | 0 | 3 | none |
| 25 | The stepper wraps a part and does not carry to the next one | 3 | 0 | 3 | none |
| 26 | M. Several dates | 3 | 0 | 3 | none |
| 27 | O. Month and year jump | 2 | 0 | 2 | none |
| 28 | H. Copy, paste, cut and a context menu | 2 | 0 | 2 | none |
| 29 | G. Week numbers | 1 | 0 | 1 | none |

### Kept items

| Capability | Stack Overflow, SwiftUI on any platform | GitHub | Reddit |
| :--- | :--- | :--- | :--- |
| C. Bezel, border, background, colors and font | [60560184](https://stackoverflow.com/questions/60560184), [71254763](https://stackoverflow.com/questions/71254763), [63551291](https://stackoverflow.com/questions/63551291), [62163989](https://stackoverflow.com/questions/62163989), [63947810](https://stackoverflow.com/questions/63947810), [66887540](https://stackoverflow.com/questions/66887540), [64822637](https://stackoverflow.com/questions/64822637), [64261653](https://stackoverflow.com/questions/64261653), [74136371](https://stackoverflow.com/questions/74136371), [77967754](https://stackoverflow.com/questions/77967754), [67496298](https://stackoverflow.com/questions/67496298), [69351056](https://stackoverflow.com/questions/69351056), [76259696](https://stackoverflow.com/questions/76259696), [64421858](https://stackoverflow.com/questions/64421858), [73045736](https://stackoverflow.com/questions/73045736), [65921812](https://stackoverflow.com/questions/65921812), [79344359](https://stackoverflow.com/questions/79344359), [75210303](https://stackoverflow.com/questions/75210303), [79338067](https://stackoverflow.com/questions/79338067), [79176049](https://stackoverflow.com/questions/79176049) | [wxWidgets 16807](https://github.com/wxWidgets/wxWidgets/issues/16807), [maui 20904](https://github.com/dotnet/maui/issues/20904), [Lantern 18](https://github.com/SongKyuSeob/Lantern/issues/18) | None |
| B. Display format of the field | [59051670](https://stackoverflow.com/questions/59051670), [64093723](https://stackoverflow.com/questions/64093723), [59055920](https://stackoverflow.com/questions/59055920), [72979497](https://stackoverflow.com/questions/72979497), [70600023](https://stackoverflow.com/questions/70600023), [63795080](https://stackoverflow.com/questions/63795080), [76394276](https://stackoverflow.com/questions/76394276), [62271628](https://stackoverflow.com/questions/62271628), [62566309](https://stackoverflow.com/questions/62566309), [60044686](https://stackoverflow.com/questions/60044686), [78257806](https://stackoverflow.com/questions/78257806), [78125331](https://stackoverflow.com/questions/78125331), [74439507](https://stackoverflow.com/questions/74439507), [78153014](https://stackoverflow.com/questions/78153014), [77892689](https://stackoverflow.com/questions/77892689) | [maui 29099](https://github.com/dotnet/maui/issues/29099), [maui 8495](https://github.com/dotnet/maui/issues/8495), [TaskTick 39](https://github.com/lifedever/TaskTick/issues/39) | None |
| The action or a change notification | [58603932](https://stackoverflow.com/questions/58603932), [64206370](https://stackoverflow.com/questions/64206370), [71105448](https://stackoverflow.com/questions/71105448), [68764470](https://stackoverflow.com/questions/68764470), [61052568](https://stackoverflow.com/questions/61052568), [62380203](https://stackoverflow.com/questions/62380203) | [ExpandingDatePicker 4](https://github.com/fpotter/ExpandingDatePicker/issues/4), [Xamarin.Forms 1819](https://github.com/xamarin/Xamarin.Forms/issues/1819) | None |
| D. The selected segment, first responder and focus | [75751269](https://stackoverflow.com/questions/75751269) | [cappuccino 2263](https://github.com/cappuccino/cappuccino/issues/2263), [Xamarin.Forms 1819](https://github.com/xamarin/Xamarin.Forms/issues/1819), [FlymeUXDSketchHelper 30](https://github.com/PBBB/FlymeUXDSketchHelper/issues/30) | None |
| The time zone confuses | [59819797](https://stackoverflow.com/questions/59819797), [75289563](https://stackoverflow.com/questions/75289563), [65647206](https://stackoverflow.com/questions/65647206), [78093599](https://stackoverflow.com/questions/78093599), [69275895](https://stackoverflow.com/questions/69275895) | [MvvmCross 924](https://github.com/MvvmCross/MvvmCross/issues/924), [Kshift 280](https://github.com/wyz541/Kshift/issues/280) | None |
| R. A field that opens a calendar in a popover | None | [ExpandingDatePicker 2](https://github.com/fpotter/ExpandingDatePicker/issues/2) | None |
| A. Empty, nil or optional date | [59272801](https://stackoverflow.com/questions/59272801), [66696263](https://stackoverflow.com/questions/66696263), [59169251](https://stackoverflow.com/questions/59169251), [69032515](https://stackoverflow.com/questions/69032515), [61994800](https://stackoverflow.com/questions/61994800), [62229659](https://stackoverflow.com/questions/62229659), [76719372](https://stackoverflow.com/questions/76719372) | [maui 32266](https://github.com/dotnet/maui/issues/32266), [Zintl 109](https://github.com/candygraphics/Zintl/issues/109), [master-todo 44](https://github.com/amierlorenz/master-todo/issues/44) | None |
| Another look, or a wish for another calendar control | [67480453](https://stackoverflow.com/questions/67480453), [61464457](https://stackoverflow.com/questions/61464457) | [Stacksmith 64](https://github.com/uliwitness/Stacksmith/issues/64), [FSCalendar 1254](https://github.com/WenchaoD/FSCalendar/issues/1254), [present 1](https://github.com/terriann/present/issues/1), [master-todo 44](https://github.com/amierlorenz/master-todo/issues/44) | None |
| A duration or time interval field | [58574463](https://stackoverflow.com/questions/58574463), [66601955](https://stackoverflow.com/questions/66601955), [60960160](https://stackoverflow.com/questions/60960160), [68470746](https://stackoverflow.com/questions/68470746), [71832561](https://stackoverflow.com/questions/71832561) | [cupertino_ui_alt 8](https://github.com/AdamMusa/cupertino_ui_alt/issues/8) | None |
| The picker inside a table, a menu or a collection view | [64141521](https://stackoverflow.com/questions/64141521) | [fluentui-apple 930](https://github.com/microsoft/fluentui-apple/issues/930) | None |
| «Today»: a default of now, a key or a button for today | [73986795](https://stackoverflow.com/questions/73986795) | [present 1](https://github.com/terriann/present/issues/1), [master-todo 44](https://github.com/amierlorenz/master-todo/issues/44) | None |
| K. Range selection | [77784068](https://stackoverflow.com/questions/77784068), [78066537](https://stackoverflow.com/questions/78066537) | [DateRangePicker 19](https://github.com/Timing-GmbH/DateRangePicker/issues/19) | None |
| S. Localization, calendars, first weekday | [58610557](https://stackoverflow.com/questions/58610557), [66301334](https://stackoverflow.com/questions/66301334), [65447127](https://stackoverflow.com/questions/65447127), [79713104](https://stackoverflow.com/questions/79713104) | [maui 15744](https://github.com/dotnet/maui/issues/15744), [maui 30090](https://github.com/dotnet/maui/issues/30090) | None |
| L. Unavailable or disabled dates | [63040285](https://stackoverflow.com/questions/63040285), [67426206](https://stackoverflow.com/questions/67426206), [72073423](https://stackoverflow.com/questions/72073423), [66285872](https://stackoverflow.com/questions/66285872), [72944383](https://stackoverflow.com/questions/72944383), [78229378](https://stackoverflow.com/questions/78229378) | [mac-ibm-notifications 228](https://github.com/IBM/mac-ibm-notifications/issues/228) | None |
| `UIDatePicker` on Mac Catalyst | None | [maui 16224](https://github.com/dotnet/maui/issues/16224), [maui 34848](https://github.com/dotnet/maui/issues/34848), [finanzuebersicht 239](https://github.com/Thomas-Menzl-Softwareentwicklung/finanzuebersicht/issues/239) | None |
| J. Larger steps | [60376694](https://stackoverflow.com/questions/60376694), [58976654](https://stackoverflow.com/questions/58976654), [71208959](https://stackoverflow.com/questions/71208959), [74118487](https://stackoverflow.com/questions/74118487) | None | None |
| F. Size of the graphical calendar | None | [present 1](https://github.com/terriann/present/issues/1), [cupertino_ui_alt 120](https://github.com/AdamMusa/cupertino_ui_alt/issues/120) | None |
| Q. Accessibility and VoiceOver | None | [fluentui-apple 930](https://github.com/microsoft/fluentui-apple/issues/930), [Kshift 280](https://github.com/wyz541/Kshift/issues/280) | None |
| A crash or a hang of the SwiftUI picker on macOS | None | [cc-bar 17](https://github.com/nanvon/cc-bar/issues/17) | None |
| E. Seconds in SwiftUI's picker | [66601955](https://stackoverflow.com/questions/66601955), [60960160](https://stackoverflow.com/questions/60960160) | None | None |
| M. Several dates | None | [waterui 3941](https://github.com/water-rs/waterui/issues/3941) | None |
| H. Copy, paste, cut and a context menu | None | [healthtracker 52](https://github.com/deviantintegral/healthtracker/issues/52) | None |

The second pass gave no list of its 18 GitHub items, so this pass counted the GitHub column again
from the bodies. Row P keeps its one item, which this pass did not find again. An item of the
Radar and Feedback column that the searches returned again is not counted twice.

### What the totals say about the open items

| Item | Second pass | Final, stating the Mac | Final, with the SwiftUI questions | Suggestion |
| :--- | ---: | ---: | ---: | :--- |
| D. The selected segment and focus, by code | 15 | 17 | 18 | Before the first release. Third by items that state the Mac. |
| E. Seconds in the SwiftUI form | 2 | 2 | 4 | Before the first release. Small, and parity with AppKit. The two new questions have score 10 and 5.8k views. |
| F. The graphical style follows the control size | 4 | 6 | 6 | Before the first release. One Mac app replaced the native picker for its 20-point cells. One issue measures 138.5 by 148 points at all four control sizes. |
| G. A column of week numbers | 1 | 1 | 1 | Only on request. No new item in any source. |
| I. A slower typing timer, or none | 5 | 4 | 4 | After the first release. The third pass removed one item. This pass found none. |
| J. A larger step | 3 | 3 | 7 | Only on request for Shift, which still has 1 item. The 4 new questions ask for a minute interval, which is built. |
| A duration field | 7 | 8 | 13 | Keep the countdown as built. Seconds in it come after the first release, if the owner names the exception. 2 of the 5 new questions ask for seconds. |
| A «Today» control | 8 | 10 | 11 | After the first release, off by default. Two Mac apps drew their own «Today» button or quick choices. Half of the older items only ask how to start on today. |

### Still not read

The Reddit archive stopped answering after 21 of 70 requests. Its answer was HTTP 429 with the
text «This website does not provide free scraping resources for agents». This pass then stopped
and sent no more requests. The 21 answers cover every `NSDatePicker` query and 7 of the 14
requests for «DatePicker macOS». These were not read:

- `https://www.reddit.com/r/swift/comments/8f7e45/building_my_first_macos_app/`: the question
  behind a reply of 2018, «You will have to do it yourself by subclassing `NSDatePicker`».
  The archive gave the reply and not the question.
- `https://api.pullpush.io/reddit/search/comment/?q=%22DatePicker%20macOS%22&size=100&subreddit=macosprogramming`
- `https://api.pullpush.io/reddit/search/submission/?q=%22DatePicker%20macOS%22&size=100&subreddit=iOSProgramming`
- `https://api.pullpush.io/reddit/search/comment/?q=%22DatePicker%20macOS%22&size=100&subreddit=iOSProgramming`
- `https://api.pullpush.io/reddit/search/submission/?q=%22DatePicker%20macOS%22&size=100&subreddit=MacOS`
- `https://api.pullpush.io/reddit/search/comment/?q=%22DatePicker%20macOS%22&size=100&subreddit=MacOS`
- `https://api.pullpush.io/reddit/search/submission/?q=%22DatePicker%20macOS%22&size=100&subreddit=apple`
- `https://api.pullpush.io/reddit/search/comment/?q=%22DatePicker%20macOS%22&size=100&subreddit=apple`
- `https://api.pullpush.io/reddit/search/submission/?q=%22date%20picker%22%20Mac%20app&size=100`
- `https://api.pullpush.io/reddit/search/comment/?q=%22date%20picker%22%20Mac%20app&size=100`
- `https://api.pullpush.io/reddit/search/submission/?q=%22date%20picker%22%20Mac%20app&size=100&subreddit=swift`
- `https://api.pullpush.io/reddit/search/comment/?q=%22date%20picker%22%20Mac%20app&size=100&subreddit=swift`
- `https://api.pullpush.io/reddit/search/submission/?q=%22date%20picker%22%20Mac%20app&size=100&subreddit=SwiftUI`
- `https://api.pullpush.io/reddit/search/comment/?q=%22date%20picker%22%20Mac%20app&size=100&subreddit=SwiftUI`
- `https://api.pullpush.io/reddit/search/submission/?q=%22date%20picker%22%20Mac%20app&size=100&subreddit=macosprogramming`
- `https://api.pullpush.io/reddit/search/comment/?q=%22date%20picker%22%20Mac%20app&size=100&subreddit=macosprogramming`
- `https://api.pullpush.io/reddit/search/submission/?q=%22date%20picker%22%20Mac%20app&size=100&subreddit=iOSProgramming`
- `https://api.pullpush.io/reddit/search/comment/?q=%22date%20picker%22%20Mac%20app&size=100&subreddit=iOSProgramming`
- `https://api.pullpush.io/reddit/search/submission/?q=%22date%20picker%22%20Mac%20app&size=100&subreddit=MacOS`
- `https://api.pullpush.io/reddit/search/comment/?q=%22date%20picker%22%20Mac%20app&size=100&subreddit=MacOS`
- `https://api.pullpush.io/reddit/search/submission/?q=%22date%20picker%22%20Mac%20app&size=100&subreddit=apple`
- `https://api.pullpush.io/reddit/search/comment/?q=%22date%20picker%22%20Mac%20app&size=100&subreddit=apple`
- `https://api.pullpush.io/reddit/search/submission/?q=datePickerStyle&size=100`
- `https://api.pullpush.io/reddit/search/comment/?q=datePickerStyle&size=100`
- `https://api.pullpush.io/reddit/search/submission/?q=datePickerStyle&size=100&subreddit=swift`
- `https://api.pullpush.io/reddit/search/comment/?q=datePickerStyle&size=100&subreddit=swift`
- `https://api.pullpush.io/reddit/search/submission/?q=datePickerStyle&size=100&subreddit=SwiftUI`
- `https://api.pullpush.io/reddit/search/comment/?q=datePickerStyle&size=100&subreddit=SwiftUI`
- `https://api.pullpush.io/reddit/search/submission/?q=datePickerStyle&size=100&subreddit=macosprogramming`
- `https://api.pullpush.io/reddit/search/comment/?q=datePickerStyle&size=100&subreddit=macosprogramming`
- `https://api.pullpush.io/reddit/search/submission/?q=datePickerStyle&size=100&subreddit=iOSProgramming`
- `https://api.pullpush.io/reddit/search/comment/?q=datePickerStyle&size=100&subreddit=iOSProgramming`
- `https://api.pullpush.io/reddit/search/submission/?q=datePickerStyle&size=100&subreddit=MacOS`
- `https://api.pullpush.io/reddit/search/comment/?q=datePickerStyle&size=100&subreddit=MacOS`
- `https://api.pullpush.io/reddit/search/submission/?q=datePickerStyle&size=100&subreddit=apple`
- `https://api.pullpush.io/reddit/search/comment/?q=datePickerStyle&size=100&subreddit=apple`
- `https://api.pullpush.io/reddit/search/submission/?q=%22DatePicker%22%20SwiftUI%20mac&size=100`
- `https://api.pullpush.io/reddit/search/comment/?q=%22DatePicker%22%20SwiftUI%20mac&size=100`
- `https://api.pullpush.io/reddit/search/submission/?q=%22DatePicker%22%20SwiftUI%20mac&size=100&subreddit=swift`
- `https://api.pullpush.io/reddit/search/comment/?q=%22DatePicker%22%20SwiftUI%20mac&size=100&subreddit=swift`
- `https://api.pullpush.io/reddit/search/submission/?q=%22DatePicker%22%20SwiftUI%20mac&size=100&subreddit=SwiftUI`
- `https://api.pullpush.io/reddit/search/comment/?q=%22DatePicker%22%20SwiftUI%20mac&size=100&subreddit=SwiftUI`
- `https://api.pullpush.io/reddit/search/submission/?q=%22DatePicker%22%20SwiftUI%20mac&size=100&subreddit=macosprogramming`
- `https://api.pullpush.io/reddit/search/comment/?q=%22DatePicker%22%20SwiftUI%20mac&size=100&subreddit=macosprogramming`
- `https://api.pullpush.io/reddit/search/submission/?q=%22DatePicker%22%20SwiftUI%20mac&size=100&subreddit=iOSProgramming`
- `https://api.pullpush.io/reddit/search/comment/?q=%22DatePicker%22%20SwiftUI%20mac&size=100&subreddit=iOSProgramming`
- `https://api.pullpush.io/reddit/search/submission/?q=%22DatePicker%22%20SwiftUI%20mac&size=100&subreddit=MacOS`
- `https://api.pullpush.io/reddit/search/comment/?q=%22DatePicker%22%20SwiftUI%20mac&size=100&subreddit=MacOS`
- `https://api.pullpush.io/reddit/search/submission/?q=%22DatePicker%22%20SwiftUI%20mac&size=100&subreddit=apple`
- `https://api.pullpush.io/reddit/search/comment/?q=%22DatePicker%22%20SwiftUI%20mac&size=100&subreddit=apple`

The Apple forum threads are the subject of the third pass, and this pass did not open them.
The other links that no pass could read are in the «Not verified» section and in the method
table of the second pass.

Limits of this pass:

- One reader sorted every item, once, from the title and the first 330 characters of the body.
- The second pass gave no list of the questions it counted. A question kept here can be in its
  count too, if its text names the Mac in passing. Four kept questions are in doubt.
- GitHub's search gives 80 issues for `NSDatePicker`. The 228 results of the second pass included pull requests.
