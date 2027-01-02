# MacDatePicker: product definition

What MacDatePicker is, for whom, and what it never does. A proposed feature belongs only when this
page allows it. Decision history lives in `docs/decisions.md` once a consequential decision exists.

## Contents

- [What it is](#what-it-is)
- [Who it is for](#who-it-is-for)
- [The job](#the-job)
- [What it does](#what-it-does)
- [What it will never do](#what-it-will-never-do)
- [How you know it worked](#how-you-know-it-worked)
- [Constraints](#constraints)
- [Limits the owner set](#limits-the-owner-set)
- [Accepted evidence gaps](#accepted-evidence-gaps)
- [Alternatives considered](#alternatives-considered)
- [Evidence on hand](#evidence-on-hand)

## What it is

MacDatePicker is an open-source Swift package with one component: a date and time picker for
macOS. It keeps the native control's parameters and capabilities and changes only how it looks.

## Who it is for

A macOS developer who uses the native graphical date picker and finds it ugly. The owner's own
apps come first, such as Panoram.

## The job

The developer wants a date picker that looks good in a modern Mac app and behaves exactly as the
native one. Today the choice is the native graphical `NSDatePicker`, whose look is the only
problem, or a custom calendar that loses the native control's behaviour.

## What it does

- **Parameter parity.** The package exposes every parameter of the native picker, with the same
  names and defaults, and beyond them only the capabilities listed under the three kinds below.
  The full list is read from Apple's documentation site by `scripts/parity_lists.py` into
  `docs/parity/`, never from memory.
  - SwiftUI: every `DatePicker` initializer (the title or label, `selection`, `in:` with closed
    and partial ranges, `displayedComponents`).
  - AppKit: every public `NSDatePicker` property and delegate method (`dateValue`,
    `timeInterval`, `minDate`, `maxDate`, `datePickerStyle`, `datePickerMode`,
    `datePickerElements`, `calendar`, `locale`, `timeZone`, `isBezeled`, `isBordered`,
    `drawsBackground`, `backgroundColor`, `textColor`, `presentsCalendarOverlay`, and `delegate`
    validation). The Cocoa bindings the native control exposes work both ways, and `dateValue`,
    `timeInterval`, `minDate` and `maxDate` are key-value observing compliant
    ([#8](https://github.com/martonpaulo/MacDatePicker/issues/8)).
- **Environment parity.** It reacts to every SwiftUI environment value and modifier the native
  control reacts to, the same way, and ignores each one the native control ignores. The native
  `DatePicker` was measured on macOS 27.2, each value against its default
  ([#58](https://github.com/martonpaulo/MacDatePicker/issues/58)).
  - Followed, as natively: `controlSize` in the text styles, `disabled` and `isEnabled`,
    `colorScheme`, `labelsHidden`, `locale`, `calendar` and `timeZone`.
  - Ignored, as natively: `font` and the dynamic type sizes (only the label changes),
    `layoutDirection`, and `controlSize` in the graphical style. The order of the parts comes from
    the locale alone ([#22](https://github.com/martonpaulo/MacDatePicker/issues/22)). With
    `focusable(false)` the native `NSDatePicker` still takes the keyboard focus, and the package
    does not read the value either.
  - `tint`: the native control ignores it in the field and in the graphical style. MacDatePicker's
    selection follows it, a capability of the first kind below.
  - Not measured against the native control: `focused` and `help`. Focus needs a key window and a
    tooltip needs a pointer over a shown view, and the measurement shows no window. Both are
    SwiftUI's own behaviour for any view.
  - Accessibility settings: under Increase Contrast the system colours take their stronger
    variants, a pressed part and the disabled look take stronger fixed values, and the band of a
    range gains an outline in the accent colour, at least 3:1 against the surface, over its usual
    fill, so its ends and today's number keep their contrast
    ([#96](https://github.com/martonpaulo/MacDatePicker/issues/96)). Differentiate Without Colour
    needs no change: no state is told by colour alone, as the selected day is a filled circle, a
    range is a band, and a disabled control is dimmed as a whole. Reduce Motion and Reduce
    Transparency have nothing to change: the control has no material, and its one animation is
    the system's own focus ring around the field.
- **Looks like the other native inputs.** At each control size the text styles have the height,
  the fill, the outline, the corners and the baseline of the native text field, and the native
  stepper beside it. In a grouped form the stepper stands inside the field's box, as in SwiftUI's
  number field with arrows. The native date picker's own field, lower and with other arrows, is
  not the reference ([#188](https://github.com/martonpaulo/MacDatePicker/issues/188)). The field keeps inside the control's frame in every locale
  ([#147](https://github.com/martonpaulo/MacDatePicker/issues/147)).
- **Keeps the Mac shape of the typing field.** The text styles stay an editable field with a
  stepper, as on the Mac, with the behaviour of the native `NSDatePicker` field. The package
  draws the field, the stepper and the clock itself. The field in use has the system's focus ring
  around its box, as every native input, and marks its segment in the system's selected content
  colour, or the tint ([#188](https://github.com/martonpaulo/MacDatePicker/issues/188)). Each separator keeps its place in the line of
  text, and the day and the month have two digits unless the app chooses otherwise, so a date
  always fills the field. The iOS capsule shape was compared and not chosen.
- **Has three kinds of capability.** A capability belongs to exactly one kind, and with none set
  the control behaves as the native macOS one, so a plain replacement changes nothing. Each added
  capability is an added parameter with a default, never a changed native one.
  1. **What the native macOS control offers.** Always present, with the native names and defaults:
     the parameter and environment parity above. In SwiftUI the AppKit frame and colours are
     modifiers (`macDatePickerBezeled`, `macDatePickerBordered`, `macDatePickerBackground`,
     `macDatePickerTextColor`), and the selection follows `tint`, as `tintColor` on the control.
     The seconds, which SwiftUI's components lack on macOS, are a modifier too
     (`macDatePickerSeconds`, [#9](https://github.com/martonpaulo/MacDatePicker/issues/9)).
  2. **What the native iOS controls offer and macOS lacks.** Off by default, except the month and
     year jump, which is on ([#190](https://github.com/martonpaulo/MacDatePicker/issues/190)). The list is read
     from Apple's documentation site into `docs/parity/ios.json` (`UIDatePicker`, `UICalendarView`
     and its selection and decoration types, SwiftUI `DatePicker` and `MultiDatePicker`), never
     from memory. That file records the members and decides nothing: the Built, Not built and Not
     adopted lists here decide ([#56](https://github.com/martonpaulo/MacDatePicker/issues/56)).
     - Built: the month and year jump (`allowsMonthYearJump`); the optional date (`optionalDate`
       kind, `selectedDate`, cleared with Delete, and with a click on the selected day under
       `allowsDeselectingDate`, as `UICalendarSelectionSingleDateDelegate` lets `nil` be selected,
       [#93](https://github.com/martonpaulo/MacDatePicker/issues/93)); unavailable days (`canSelectDate`); the minute
       interval (`minuteInterval`, `roundsToMinuteInterval`); several days and a whole week
       (`multipleDates` and `weekOfYear` kinds; Command-click adds or removes a day, as in a Mac
       list); marks on days (`dayMark`, `reloadDayMarks(for:)`); the visible month
       (`visibleDateComponents`, `visibleDateComponentsDidChange`).
     - In SwiftUI: a modifier for each, `MacDatePicker` initializers for the optional date and
       the week, and `MacMultiDatePicker`.
     - Not built: a custom view as a mark, a font design and animated setters.
     - Not adopted: the countdown duration of iOS, which stops at minutes. The owner removed it
       ([#3](https://github.com/martonpaulo/MacDatePicker/issues/3)); the duration field of the
       third kind takes its place.
  3. **What developers ask for and neither control offers.** Off by default. One enters only with
     evidence of real demand, recorded in a research note
     ([what the Mac date picker lacks](research/2026-12-missing-capabilities.md)).
     - No date in the text styles: the `optionalDate` kind shows dashes for each segment, and
       Delete clears the date.
     - A display format for the text styles: `fieldFormat`, a `MacDatePickerFieldFormat` (leading
       zeros, a weekday, the clock of the hour, the year alone).
     - Copy, Paste and Cut in the text styles. On by default, by the
       owner's decision: they change nothing until the person asks for them. `allowsCopyAndPaste`
       turns them off.
     - Undo and Redo of each change the person makes: `allowsUndo`, as `NSTextView.allowsUndo`,
       and `macDatePickerUndo` in SwiftUI. Off by default
       ([#85](https://github.com/martonpaulo/MacDatePicker/issues/85)).
     - The selected segment of the field, read and set by code: `selectedElement`, a
       `MacDatePickerElement`, with `selectedElementDidChange` for the person's own change and
       `macDatePickerSelectedElement` in SwiftUI
       ([#6](https://github.com/martonpaulo/MacDatePicker/issues/6)).
     - A duration field: the `duration` kind shows `duration`, a length of time from 0 to
       `maxDuration`, as hours, minutes and seconds in the field with its stepper, with no date
       and no AM or PM. In SwiftUI, `MacDatePicker(duration:)` binds a `TimeInterval` or a
       `Duration` ([#7](https://github.com/martonpaulo/MacDatePicker/issues/7)).
- **Gives every iOS capability a Mac form.** An extension takes what the iOS control can do, not
  how it looks or is operated there. It uses Mac controls and input: pointer, keyboard, popovers,
  fields and steppers, at Mac sizes. A capability whose iOS form is touch-only, such as the
  wheels, gets a Mac form (a field with a stepper), never a copied wheel.
- **Draws the month grid in the look of the iOS calendar.** The graphical style shows it beside
  the clock, and the calendar overlay of the text styles opens it in a panel under the field that
  never takes the keyboard, as the native overlay's panel, so the field keeps the keys
  ([#51](https://github.com/martonpaulo/MacDatePicker/issues/51)). Each day is a circle, the tint is the accent colour, and the month title is bold. The title writes the month in full where it fits, as Apple's calendars on the iPhone and the iPad do. A title with no room between the leading edge and the navigation controls takes the locale's short month name, then loses its era, and only then is cut with an ellipsis, in the same font. Assistive technology reads the full title with its era, and the list of years keeps the era ([#160](https://github.com/martonpaulo/MacDatePicker/issues/160), [#161](https://github.com/martonpaulo/MacDatePicker/issues/161)).
  The selected day is a filled circle of the tint, today too. Today is a circle of the tint at
  12 % behind its number, as `UICalendarView` draws it, and the number keeps the text colour, so it
  reads at 4.5:1 or more with any tint ([#105](https://github.com/martonpaulo/MacDatePicker/issues/105)).
  The dot between the month's arrows shows the selected date's month, and is off while that month
  is shown ([#189](https://github.com/martonpaulo/MacDatePicker/issues/189)).
- **Is fully accessible.** VoiceOver reads it as a date picker, and each day is a button with its
  full date. The grid is navigated by week, and Full Keyboard Access works. It follows the system accent
  colour and Increase Contrast, and it adds no animation of its own for Reduce Motion to change.
- **Follows the system's regional settings.** The locale, the first weekday and the calendar come
  from Foundation, and every word in the interface comes from a Foundation formatter.

Each of the three parities is checked by a test wherever a test can check it.

## What it will never do

| Never | Reason | Reopens when |
| :--- | :--- | :--- |
| iOS or any platform other than macOS | The native iOS picker is already good; the owner wants macOS only. | Never, by the owner's choice. |
| A control, field or option that neither native control offers and no research note shows developers asking for | The package follows Apple's own controls and real demand, and invents nothing. | A research note records the demand. |
| A capability the native control lacks, turned on by default, except Copy, Paste and Cut, and the month and year jump | It is a drop-in replacement. | Never, by the owner's choice. |
| A dependency | Other developers embed the component. | Never, by the owner's choice. |
| Its own colour or font assets | It uses system tokens only, to feel native. | Never, by the owner's choice. |

## How you know it worked

An app replaces its native graphical date picker with MacDatePicker and changes no other code
than the type name. It keeps the same behaviour in every environment the native control supports. No
baseline or target number exists yet.

## Constraints

- macOS only, on AppKit and SwiftUI.
- The date rules (the month grid's arithmetic, ranges, steps and validation) live in a target with
  no interface code, which builds and tests on Linux. The control target needs macOS
  ([martonpaulo/workbench#2659](https://github.com/martonpaulo/workbench/issues/2659)).
- Look and interaction follow Apple's own current components, in the order the `Look and interaction`
  policy of `AGENTS.md` records ([#60](https://github.com/martonpaulo/MacDatePicker/issues/60)).
- English is the only language of the package's own text. It holds no interface word of its own.
- No landing page: a library needs none. After the first release it is announced on martonpaulo.com
  and listed on the Swift Package Index ([#4](https://github.com/martonpaulo/MacDatePicker/issues/4)).
- Every Swift macOS project of the owner adopts it, as Workbench's standard
  ([martonpaulo/workbench#2662](https://github.com/martonpaulo/workbench/issues/2662)).

## Limits the owner set

| Limit | Value | Owner of the rule | Decided | Status |
| :--- | :--- | :--- | :--- | :--- |
| Minimum platform | macOS 27 | `platforms` in `Package.swift` | owner, 2026-12-08 | replaced |
| Minimum platform | macOS 26, on Apple silicon and on Intel, with both test suites run on each by every push that changes Swift inputs ([#191](https://github.com/martonpaulo/MacDatePicker/issues/191)) | `platforms` in `Package.swift`, `scripts/validate.sh` and the `minimum` jobs of `validate.yml` | owner, 2026-12-21; Intel, 2026-12-22 | current |
| Package dependencies | 0 | `scripts/validate.sh` | owner, 2026-12-08 | current |
| Disabled look | The whole control dims: title, weekdays, days and clock. The native graphical style dims only the title. | the graphical views in `Sources/MacDatePicker` | owner, 2026-12-08 | current |
| Graphical size | Larger than native: 13 pt text and 30 pt day cells, against the native 139 by 148 pt month. Date and time share one surface. | the graphical views in `Sources/MacDatePicker` | owner, 2026-12-08 | current |
| Text styles | Field and stepper, as on the Mac (option B of the comparison sheet) | the text views in `Sources/MacDatePicker` | owner, 2026-12-08 | replaced |
| Text styles | Field and stepper with the look of the native text field and the native stepper, the stepper inside the box in a grouped form, and the system's focus ring ([#188](https://github.com/martonpaulo/MacDatePicker/issues/188)) | `NativeInputLookTests` | owner, 2026-12-17 | current |
| Speed | As fast and fluid as the native control. A change costs no formatting and no accessibility rebuild, and a change with its redraw takes at most 1.5 times what the native control takes for the same. | `SpeedTests` and `ResponsivenessTests`, run by `make speed` and `make test` | owner, 2026-12-08; the factor is the agent's proposal | current |
| Size on disk | As small as it can be: no bundled image, font or other resource, no dependency, and at most 512 KiB of compiled code and data (166 KiB on 2026-12-08). | `scripts/size_check.sh` and `scripts/validate.sh` | owner, 2026-12-08; the budget is the agent's proposal | replaced |
| Size on disk | One package with one limit: at most 768 KiB (786,432 bytes) of compiled code and data, with no bundled image, font or other resource and no dependency ([#3](https://github.com/martonpaulo/MacDatePicker/issues/3)). | `scripts/size_check.sh` and `scripts/validate.sh` | owner, 2026-12-08 | replaced |
| Size on disk | One package with one limit: an app gains at most 768 KiB (786,432 bytes) by showing MacDatePicker in place of the native control, both built in release and stripped, the number the README publishes; with no bundled image, font or other resource and no dependency ([#48](https://github.com/martonpaulo/MacDatePicker/issues/48)). | `scripts/size_check.sh` and `scripts/validate.sh` | owner, 2026-12-08 | replaced |
| Size on disk | One package with one limit: an app gains at most 800 KiB (819,200 bytes) by showing MacDatePicker in place of the native control, both built in release and stripped, the number the README publishes; with no bundled image, font or other resource and no dependency. Xcode 26.6 makes the same code 788,704 bytes on Apple silicon and 797,696 on Intel, over 768 KiB, where Xcode 27.2 made it less ([martonpaulo/workbench#3649](https://github.com/martonpaulo/workbench/issues/3649)). | `scripts/size_check.sh` and `scripts/validate.sh` | Workbench's technical default, 2027-01-02, which the owner may reverse | current |
| Literal values | None outside the token layer: every number, colour and font of a view is a token. | `TokenLayerTests` | owner, 2026-12-08 | current |
| Audit before the first release | A whole-project audit at the high level, in every area, before the `1.0.0` tag. | [#5](https://github.com/martonpaulo/MacDatePicker/issues/5) | owner, 2026-12-08 | current |
| Capabilities beyond native macOS | Every member of the native iOS date controls that macOS lacks, and what a research note shows developers asking for. Each off by default, except Copy, Paste and Cut. | `docs/parity/macos.json` for the native macOS members ([#2](https://github.com/martonpaulo/MacDatePicker/issues/2)); for the iOS members, the Built, Not built and Not adopted lists of [What it does](#what-it-does) ([#56](https://github.com/martonpaulo/MacDatePicker/issues/56)) | owner, 2026-12-08 | replaced |
| Capabilities beyond native macOS | Every member of the native iOS date controls that macOS lacks, and what a research note shows developers asking for. Each off by default, except Copy, Paste and Cut, and the month and year jump ([#190](https://github.com/martonpaulo/MacDatePicker/issues/190)). | `docs/parity/macos.json` for the native macOS members ([#2](https://github.com/martonpaulo/MacDatePicker/issues/2)); for the iOS members, the Built, Not built and Not adopted lists of [What it does](#what-it-does) ([#56](https://github.com/martonpaulo/MacDatePicker/issues/56)) | owner, 2026-12-17 | current |

## Accepted evidence gaps

- **Accessibility.** `AccessibilityTreeTests` walks from the window down, as assistive
  technology does, and reads the roles, labels and values of each style
  ([#24](https://github.com/martonpaulo/MacDatePicker/issues/24)). What VoiceOver says on a real
  screen, and the tree under a SwiftUI host, which SwiftUI builds only for assistive technology,
  have no automated test. The evidence for those is the view code, reviewed in each change that
  touches it.

## Alternatives considered

The new-project gate ran on 2026-12-08 and the owner chose to build the new project.

| Candidate | Found by | Why it was rejected | Reopens when |
| :--- | :--- | :--- | :--- |
| Smart Desk (the owner's archived project) | `own_projects.py` over the owner's projects | It is an app, not a component. No owner project does this job; its month grid is the code base to start from. | Never: its code is reused here. |
| [gkopel/nmdatepicker](https://github.com/gkopel/nmdatepicker) (MIT, 62 stars) | GitHub search | Two old AppKit files with no tests. | It gains tests and the native control's parameters. |
| [boscojwho/MacTimePicker](https://github.com/boscojwho/MacTimePicker) (MIT, 2 stars) | GitHub search | Stale. | It is maintained again and draws a month grid. |
| [pakerwreah/Calendr](https://github.com/pakerwreah/Calendr) | GitHub search | An app, not a component. | It publishes its grid as a package. |
| airbnb/HorizonCalendar, JTAppleCalendar, KVKCalendar and the other popular calendars | GitHub search | iOS only. | One of them supports macOS. |

Not checked: the App Store, Homebrew, package registries other than GitHub, and a general web
search.

## Evidence on hand

- **Code base to start from:** Panoram's `DatePickerPopover`, the Smart Desk month calendar (MIT,
  the same owner).
- **Reference only:** MacTimePicker's typing by component, nmdatepicker's day markers and its
  height of 6 weeks, and Calendr's grid visuals.
- **Parity test:** `ParitySupersetTests` fails when the package lacks a member of the native
  macOS date picker that `docs/parity/macos.json` lists, unless the list records it as an exception
  or as missing ([#2](https://github.com/martonpaulo/MacDatePicker/issues/2)).
- **What does not exist:** a screenshot. The demo app is `Tools/Sources/MacDatePickerDemo`
  ([#14](https://github.com/martonpaulo/MacDatePicker/issues/14)).
