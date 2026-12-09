# App growth beside other components

Type: reference

What an app gains in bytes when it adds MacDatePicker, beside the same measurement of other Swift
date components and of three macOS controls of another kind
([#151](https://github.com/martonpaulo/MacDatePicker/issues/151)). GitHub's macOS runner measured
every number. No number is an estimate.

## Contents

- [The numbers](#the-numbers)
- [How to read this](#how-to-read-this)
- [What was measured](#what-was-measured)
- [The packages](#the-packages)
- [Measure again](#measure-again)

## The numbers

Growth is the size of a sample app with the component, minus the size of the same app with the
nearest system control in its place.

<!-- comparison:start -->
| Package | Version | Platform | What the sample shows | Growth in bytes | Growth in KB |
| :--- | :--- | :--- | :--- | ---: | ---: |
| [MacDatePicker](https://github.com/martonpaulo/MacDatePicker) | `7f606b6` | macOS | One `MacDatePickerControl`, clock and calendar style | 728,832 | 729 |
| [DateRangePicker](https://github.com/Timing-GmbH/DateRangePicker) | `6.0` | macOS | One `DateRangePickerView` | 207,769 | 208 |
| [Mijick CalendarView](https://github.com/Mijick/CalendarView) | `1.1.1` | macOS | One `MCalendarView` in SwiftUI | 150,560 | 151 |
| [ExtendedDatePicker](https://github.com/abdullah-original/ExtendedDatePicker) | `1.4.0` | macOS | One `ExtendedDatePicker` in SwiftUI, date mode | 95,088 | 95 |
| [KeyboardShortcuts](https://github.com/sindresorhus/KeyboardShortcuts) | `3.1.0` | macOS | A shortcut recorder: one `KeyboardShortcuts.RecorderCocoa` | 326,282 | 326 |
| [ColorWellKit](https://github.com/jordanbaird/ColorWellKit) | `1.1.2` | macOS | A colour well: one `CWColorWell` | 238,768 | 239 |
| [DSFStepperView](https://github.com/dagronf/DSFStepperView) | `4.4.0` | macOS | A stepper field: one `DSFStepperView` | 181,106 | 181 |
| [HorizonCalendar](https://github.com/airbnb/HorizonCalendar) | `v2.0.0` | iOS | One `CalendarView`, vertical months, one year | 416,656 | 417 |
| [FSCalendar](https://github.com/WenchaoD/FSCalendar) | `2.8.4` | iOS | One `FSCalendar` | 190,928 | 191 |
| [JTAppleCalendar](https://github.com/patchthecode/JTAppleCalendar) | `8.0.5` | iOS | One `JTACMonthView` with its base cell, one year | 404,768 | 405 |
| [CalendarKit](https://github.com/richardtop/CalendarKit) | `1.1.16` | iOS | One `DayViewController` | 340,866 | 341 |

- DateRangePicker: 39,593 bytes of its growth are resource files beside the executable.
- KeyboardShortcuts: 14,506 bytes of its growth are resource files beside the executable.
- DSFStepperView: 3,074 bytes of its growth are resource files beside the executable.
- CalendarKit: 2,626 bytes of its growth are resource files beside the executable.

Measured by [this run of the Compare workflow](https://github.com/martonpaulo/MacDatePicker/actions/runs/48221970080) on macOS 27.0.1 with Xcode 27.2. 1 KB is 1,000 bytes.
<!-- comparison:end -->

The macOS rows and the iOS rows are not directly comparable: another platform, another SDK and
another build tool made them.

## How to read this

- **The components do different things.** MacDatePicker is a date and time picker with a month
  grid, a clock face, a text field and the members of the native control. Another row can be a
  month grid alone, a day timeline, a range picker or a control that has no date. A number says
  nothing about what a component does with its bytes.
- **The platforms differ.** An iOS sample is a UIKit app bundle that `xcodebuild` builds. A macOS
  sample is an AppKit executable that SwiftPM builds. Compare a row with the rows of its platform.
- **One configuration was measured.** Each sample shows one instance of the main view with its
  default configuration. An app that uses more of a package can keep more of its code.
- **Each package keeps its own build settings.** MacDatePicker's manifest asks the compiler to
  optimize for size ([#122](https://github.com/martonpaulo/MacDatePicker/issues/122)). The other
  packages do not, so they build with the release default, as an app that adds them builds them.
- **The numbers are of one run.** Another Xcode, another SDK or another version of a package gives
  other numbers. The table names the versions and links the run.
- **Size is one property.** This page does not measure speed, accessibility or capability.

## What was measured

- **macOS.** `swift build -c release` builds two executables: one window with the component, and
  the same window with a system control. `strip` removes every symbol from each, as
  `scripts/measure.sh size` does for MacDatePicker. Growth is the difference in bytes, plus the
  resource folders that SwiftPM writes beside the executable, which an app must ship too.
  This run did not check that SwiftPM writes the interface file and the asset catalog of a package
  in the form Xcode writes them, so that part can differ in an app that Xcode builds.
- **iOS.** `xcodebuild` builds two app bundles in the Release configuration for
  `generic/platform=iOS`, with no signing and no simulator. The settings are those of Xcode's app
  template: `-O` for the whole module and dead code stripped. Growth is the difference in bytes of
  every file of the bundle, with the executable stripped. The lowest iOS version of the samples is
  17.0.
- **The baseline.** The app without the component shows the nearest system control: the native
  date picker of AppKit, SwiftUI or UIKit for a date component, and the native search field,
  colour well or stepper for the other three.
- **The other project's code.** Each package is pinned by the commit of its version tag. Only
  SwiftPM's own resolution runs: no build script, plug-in or macro of another project. The samples
  are built and never run.

## The packages

| Package | Why it is here | Its sample |
| :--- | :--- | :--- |
| DateRangePicker | A date range control for macOS, on AppKit | [`date-range-picker.swift`](../../scripts/compare/samples/date-range-picker.swift) |
| Mijick CalendarView | A SwiftUI calendar that declares macOS support | [`mijick-calendar-view.swift`](../../scripts/compare/samples/mijick-calendar-view.swift) |
| ExtendedDatePicker | A SwiftUI date picker that declares macOS support | [`extended-date-picker.swift`](../../scripts/compare/samples/extended-date-picker.swift) |
| KeyboardShortcuts | A shortcut recorder for macOS: a custom control of another kind | [`keyboard-shortcuts.swift`](../../scripts/compare/samples/keyboard-shortcuts.swift) |
| ColorWellKit | A colour well for macOS that replaces the system one | [`color-well-kit.swift`](../../scripts/compare/samples/color-well-kit.swift) |
| DSFStepperView | A stepper field for macOS that replaces the system stepper | [`dsf-stepper-view.swift`](../../scripts/compare/samples/dsf-stepper-view.swift) |
| HorizonCalendar | A calendar for iOS, on UIKit | [`horizon-calendar.swift`](../../scripts/compare/samples/horizon-calendar.swift) |
| FSCalendar | A calendar for iOS, in Objective-C | [`fs-calendar.swift`](../../scripts/compare/samples/fs-calendar.swift) |
| JTAppleCalendar | A calendar for iOS, on UIKit | [`jt-apple-calendar.swift`](../../scripts/compare/samples/jt-apple-calendar.swift) |
| CalendarKit | A day timeline for iOS, on UIKit | [`calendar-kit.swift`](../../scripts/compare/samples/calendar-kit.swift) |

Platform support was read from each package's own `Package.swift` at the pinned version. The
pinned commits are in [`packages.json`](../../scripts/compare/packages.json). DSFStepperView
resolved its own dependency DSFAppearanceManager at 3.7.0 in this run; no other package resolved a
dependency.

## Measure again

1. Change a version and its commit in `scripts/compare/packages.json`, or add a package with its
   sample file.
2. Run the Compare workflow from the Actions tab of the repository.
3. Copy `app-growth.json` from the `app-growth` artifact of the run to this folder.
4. Write the table:

```sh
python3 -B scripts/comparison.py write
```

`make validate` fails when the table differs from [`app-growth.json`](app-growth.json).
