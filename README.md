<div align="center">

# MacDatePicker

Drop-in date and time picker for macOS: the native control's parameters and behaviour with an iOS-style month grid. SwiftUI and AppKit, no dependencies.

[![Validate](https://img.shields.io/github/actions/workflow/status/martonpaulo/MacDatePicker/validate.yml?branch=main&style=flat&labelColor=30363d&label=validate)](https://github.com/martonpaulo/MacDatePicker/actions/workflows/validate.yml)

[![Swift 6.4](https://img.shields.io/badge/Swift-6.4-0a66c8?style=flat&labelColor=30363d)](https://swift.org/)
[![License](https://img.shields.io/github/license/martonpaulo/MacDatePicker?style=flat&labelColor=30363d&color=0a66c8)](LICENSE)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme/hero-dark.png">
  <img src="docs/readme/hero-light.png" width="704" alt="The native graphical date picker of macOS with its small month and its clock, and beside it MacDatePicker with the same date and time: a larger month grid in the look of the iOS calendar, the selected day in a filled circle of the accent colour, and a clock on the same surface.">
</picture>

</div>

MacDatePicker is a Swift package with one component, for a developer who uses the native date
picker of macOS and wants a better month grid. **It changes the look, not the behaviour.**

- `MacDatePickerControl` has every property of `NSDatePicker`, with the same names, types and
  defaults. `MacDatePicker` has every initializer of SwiftUI's `DatePicker`.
- The text styles stay an editable field with a stepper, as on the Mac. The month grid is drawn in
  the look of the iOS calendar: each day a circle, the selection in the accent colour, and today
  a light circle of it behind a number that stays readable.
- Every word comes from a Foundation formatter, in the person's locale and calendar.
- With no extension turned on, it behaves as the native control.

---

<br />

## Usage

### SwiftUI

Two names change:

- `DatePicker` becomes `MacDatePicker`.
- `datePickerStyle(_:)` becomes `macDatePickerStyle(_:)`.

```swift
import MacDatePicker
import SwiftUI

struct EventForm: View {
    @State private var start = Date.now

    var body: some View {
        MacDatePicker(
            "Start",
            selection: $start,
            displayedComponents: [.date, .hourAndMinute]
        )
        .macDatePickerStyle(.graphical)
    }
}
```

### AppKit

Change `NSDatePicker` to `MacDatePickerControl`:

```swift
import AppKit
import MacDatePicker

func makeStartPicker() -> MacDatePickerControl {
    let picker = MacDatePickerControl(frame: .zero)
    picker.datePickerStyle = .clockAndCalendar
    picker.datePickerElements = [.yearMonthDay, .hourMinute]
    picker.dateValue = .now
    picker.sizeToFit()
    return picker
}
```

The target, the action, the delegate and the Cocoa bindings work as they
do for `NSDatePicker`, and the delegate's method is optional. The class
loads from a nib and can be subclassed. A nib keeps only what `NSControl`
stores, so set the date picker's properties in code, in `awakeFromNib()`.

<br />

## Installation

macOS 27 or later, Swift 6.4 (Xcode 27).

In Xcode, choose File > Add Package Dependencies and enter
`https://github.com/martonpaulo/MacDatePicker`. In a `Package.swift`:

```swift
.package(
    url: "https://github.com/martonpaulo/MacDatePicker",
    from: "1.0.0"
),
```

Then add the `MacDatePicker` product to your target. The package has no release yet, so until
`1.0.0` exists, depend on the `main` branch.

---

<br />

## Gallery

In each picture, the native control is at the left and MacDatePicker at the right, under the same
settings. The pictures follow the light or the dark appearance of your system.

**The month**

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme/month-dark.png">
  <img src="docs/readme/month-light.png" width="704" alt="The native graphical picker showing one month, and MacDatePicker showing the same month: each day in a circle, today in a light circle of the accent colour, the selected day in a filled one.">
</picture>

**A range of days**

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme/range-dark.png">
  <img src="docs/readme/range-light.png" width="704" alt="The native picker in range mode with a run of days marked, and MacDatePicker with the same range: the days of the range joined by a band of the accent colour.">
</picture>

**The text styles**

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme/text-styles-dark.png">
  <img src="docs/readme/text-styles-light.png" width="704" alt="The field and the field with a stepper of the native picker, and the same two styles of MacDatePicker, with the same date, time and size.">
</picture>

**The accent colour**

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme/accent-dark.png">
  <img src="docs/readme/accent-light.png" width="704" alt="MacDatePicker's month in several accent colours of macOS, beside the native picker under the same setting: the selected day and today take the colour.">
</picture>

**A minimum and a maximum**

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme/limits-dark.png">
  <img src="docs/readme/limits-light.png" width="704" alt="Both pickers with a minimum and a maximum date: the days outside the limits are dimmed and cannot be chosen.">
</picture>

**Disabled**

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme/disabled-dark.png">
  <img src="docs/readme/disabled-light.png" width="704" alt="Both pickers disabled: the native one dims its title, and MacDatePicker dims the whole control.">
</picture>

**A right-to-left language**

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme/right-to-left-dark.png">
  <img src="docs/readme/right-to-left-light.png" width="704" alt="Both pickers in Arabic: the days run from the right, the arrows of the month are mirrored, and the words and digits come from the locale.">
</picture>

**Another calendar**

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme/calendars-dark.png">
  <img src="docs/readme/calendars-light.png" width="704" alt="Both pickers in the Japanese calendar: the year is shown with its era, in Japanese.">
</picture>
<br />

## Capabilities

Beyond the native control, each capability is a parameter with a default that turns it off, so a
plain replacement changes nothing. Copy, Paste and Cut are the one exception: on by default, they
change nothing until the person uses them.

| Capability | AppKit, then SwiftUI |
| :--- | :--- |
| Month and year jump | `allowsMonthYearJump`<br />`macDatePickerMonthYearJump(_:)` |
| Visible month, the selection's month by default | `visibleDateComponents`, `visibleDateComponentsDidChange`<br />`macDatePickerVisibleDateComponents(_:)` |
| A date that can be absent | `selectionKind = .optionalDate`, `selectedDate`<br />a `Binding<Date?>` |
| A click on the selected day clears an absent-able date | `allowsDeselectingDate`<br />`macDatePickerDateDeselection(_:)` |
| Several days | `selectionKind = .multipleDates`, `selectedDates`<br />`MacMultiDatePicker` |
| A whole week | `selectionKind = .weekOfYear`, `selectedWeekOfYear`<br />`MacDatePicker(weekOfYear:)` |
| Unavailable days | `canSelectDate`<br />`macDatePickerSelectableDates(_:)` |
| Marks on days | `dayMark`, `reloadDayMarks(for:)`<br />`macDatePickerDayMarks(_:)` |
| Minute interval, 1 minute by default | `minuteInterval`, `roundsToMinuteInterval`<br />`macDatePickerMinuteInterval(_:rounds:)` |
| A length of time | `selectionKind = .duration`, `duration`, `maxDuration`<br />`MacDatePicker(duration:)` |
| Field format, the native layout by default | `fieldFormat`<br />`macDatePickerFieldFormat(_:)` |
| Selected segment of the field, the first segment in reading order by default | `selectedElement`, `selectedElementDidChange`<br />`macDatePickerSelectedElement(_:)` |
| Copy, Paste and Cut, **on** by default | `allowsCopyAndPaste`<br />`macDatePickerCopyAndPaste(_:)` |
| Undo and Redo of the person's changes | `allowsUndo`<br />`macDatePickerUndo(_:)` |

### How each capability looks

MacDatePicker alone: the native control of macOS has none of these.

| | |
| :---: | :---: |
| **Month and year jump**<br /><picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/month-year-jump-dark.png"><img src="docs/readme/month-year-jump-light.png" width="340" alt="MacDatePicker's month with the month and the year of its title as two pop-up buttons, and the list of months open."></picture> | **A date that can be absent**<br /><picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/optional-date-dark.png"><img src="docs/readme/optional-date-light.png" width="340" alt="MacDatePicker's month with no day selected, and its field showing an empty value."></picture> |
| **Several days**<br /><picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/multiple-dates-dark.png"><img src="docs/readme/multiple-dates-light.png" width="340" alt="MacDatePicker's month with five separate days selected, each in a filled circle."></picture> | **A whole week**<br /><picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/week-dark.png"><img src="docs/readme/week-light.png" width="340" alt="MacDatePicker's month with the seven days of one week selected together."></picture> |
| **Unavailable days**<br /><picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/unavailable-days-dark.png"><img src="docs/readme/unavailable-days-light.png" width="340" alt="MacDatePicker's month with the weekends dimmed: they cannot be chosen."></picture> | **Marks on days**<br /><picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/day-marks-dark.png"><img src="docs/readme/day-marks-light.png" width="340" alt="MacDatePicker's month with a dot of colour on some days."></picture> |
| **Minute interval**<br /><picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/minute-interval-dark.png"><img src="docs/readme/minute-interval-light.png" width="340" alt="MacDatePicker's clock and field moving in steps of fifteen minutes."></picture> | **A length of time**<br /><picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/duration-dark.png"><img src="docs/readme/duration-light.png" width="340" alt="MacDatePicker's field showing a length of time in hours and minutes, with its stepper."></picture> |

SwiftUI also gets what `DatePicker` lacks and `NSDatePicker` has:

| What | Modifier |
| :--- | :--- |
| The seconds | `macDatePickerSeconds(_:)` |
| The bezel | `macDatePickerBezeled(_:)` |
| The border | `macDatePickerBordered(_:)` |
| The background | `macDatePickerBackground(_:)` |
| The text colour | `macDatePickerTextColor(_:)` |

<br />

## Parity with the native control

[`docs/parity/macos.json`](docs/parity/macos.json) lists each member that Apple documents for the
native date controls, read from Apple's documentation. A test fails when the package lacks a member
that the list does not record as an exception.

- **AppKit.** `MacDatePickerControl` has each property of `NSDatePicker`, with the same name, type
  and default. The style, mode and element types are AppKit's own.
- **SwiftUI.** `MacDatePicker` has each initializer of `DatePicker`. Each native style has a style
  of the same name here, from `.field` to `.graphical`.
- **Environment.** The control follows each environment value that the native one follows, and
  ignores each one that it ignores. One thing is added: the selection follows the tint.

A few native members have no counterpart, each for a recorded reason:

- **The cell.** The control is drawn by views, so it has no `NSDatePickerCell`. Each property of
  the cell is on the control, with the same name.
- **The cell's delegate.** `MacDatePickerDelegate` takes its place. Its one method takes the
  control and the proposed values, and it is optional, as natively.
- **The style modifier.** It is `macDatePickerStyle(_:)`. A second `datePickerStyle(_:)` would be
  ambiguous for a native picker in the same app.

<br />

## Accessibility and localization

- **Each part has its own element.** A day is a button with its full date, and a segment of the
  field is an adjustable element. The native control is one element for its whole calendar.
- **The keyboard.** In the month, the arrow keys move by day and by week, and Full Keyboard Access
  works. The field is edited by segment, as the native field.
- **The system's settings.** The selection follows the accent colour, and Increase Contrast makes
  the pressed and the disabled looks stronger. The control has no animation and no material, so
  Reduce Motion and Reduce Transparency have nothing to change.
- **Every calendar and locale of Foundation.** The order of the parts, the separators, the words,
  the digits and the first day of the week come from Foundation. In a right-to-left language, the
  field and the month run from the right.
- **No word of its own.** The package has no string to translate.

Tests read the accessibility tree from the window down, as assistive technology does, and perform
its actions. [Limitations](#limitations) says what no test covers.

<br />

## Questions

**Why macOS only?** The date pickers of iOS already look good. The package exists for the
graphical style of the Mac, which is the one part it redraws.

**Why no option for a colour, a font or a size of its own?** Every colour and font is the
system's, so the control looks native in any app and any appearance. The package adds only what
Apple's date controls have on iOS, or what its research notes show developers asking for. The
list is under [Capabilities](#capabilities).

**How does it differ from the native control?** The month grid has the look of the iOS calendar
and is larger, and a disabled control dims as a whole. Assistive technology reaches each day and
each segment. The package adds its own code to your app, which the native control does not:
see [Size](#size).

**Can one app use both?** Yes. No name of the package is a name of the native control, so a
native picker and its style modifier keep working beside it.

<br />

## Documentation

The DocC catalog is in
[`Sources/MacDatePicker/MacDatePicker.docc`](Sources/MacDatePicker/MacDatePicker.docc), and
`make docs` builds it. It has a getting-started article, one article per capability and the
member-by-member mapping from the native control.

- [`CONTRIBUTING.md`](CONTRIBUTING.md): where code goes, the demo app and the checks.
- [`docs/product.md`](docs/product.md): what the package does, and what it will never do.
- [`CHANGELOG.md`](CHANGELOG.md): what changed.

<br />

## Size

The native control is part of AppKit, so it adds nothing to an app. MacDatePicker adds its own
compiled code to every app that links it: the growth of a sample app is in
[Measured against the native control](#-measured-against-the-native-control), which `make measure` writes.

---

<br />

## 🛠 Commands

Xcode 27.2 with Swift 6.4, and SwiftLint 0.65.1.

```bash
git clone https://github.com/martonpaulo/MacDatePicker.git
cd MacDatePicker
make check
```

| Command | What it does |
| :--- | :--- |
| `make check` | Runs build, lint, tests, the demo app's self-check, the documentation build, the repository checks, the speed check and the size check; the gate before every commit. |
| `make build` | Builds the package and fails on any warning. |
| `make test` | Runs the Swift Testing suites. |
| `make docs` | Builds the DocC catalog and fails on a warning in it or a new one in the Swift sources. |
| `make lint` | Runs SwiftLint and swift-format lint without changing files. |
| `make format` | Rewrites the sources with swift-format. |
| `make demo` | Opens the demo app: every style and capability beside the native control. |
| `make validate` | Checks the repository's invariants, text and links; needs no compiler. |
| `make measure` | Measures the control against the native one on a Mac into `docs/measurements.json`; `make measure-readme` writes the README section from it. |
| `make clean` | Removes the build folders. |

On Linux, `make build test` builds and tests the date rules alone.

<br />

## Targets

| Target | Holds | Builds on |
| :--- | :--- | :--- |
| `MacDatePickerKit` | The date rules: the month grid's arithmetic, ranges, steps and validation. It imports only Foundation. | macOS and Linux |
| `MacDatePicker` | The control: an AppKit control and its SwiftUI wrapper. | macOS |

---

<br />

<!-- measurements:start -->
## 📏 Measured against the native control

Measured on macOS 27.2.1 with Xcode 27.2, at commit `a538421`. `make measure` writes the numbers to [`docs/measurements.json`](docs/measurements.json), and this section is generated from that file. Every extension is off unless a row names one.

### Speed

| Case | Style | Native | MacDatePicker | Result |
| :--- | :--- | ---: | ---: | :--- |
| a new date, redrawn | graphical | 2.671&nbsp;ms | 1.970&nbsp;ms | $\color{green}{\textsf{▲}}$&nbsp;1.36×&nbsp;faster |
| a new date, redrawn | text field | 2.329&nbsp;ms | 0.794&nbsp;ms | $\color{green}{\textsf{▲▲}}$&nbsp;2.9×&nbsp;faster |

$\color{green}{\textsf{▲}}$ MacDatePicker is better, – about the same, $\color{red}{\textsf{▼}}$ the native control is better; two triangles mean a factor of 2 or more, and the words after a mark say the same. Times are in milliseconds (ms). A factor is the slower time divided by the faster one, taken before rounding. Each time is measured in five blocks of rounds, and two times are «about the same» when they differ by less than the blocks of that row differ among themselves: at most 14% in this run.

### Size

| Measure | Native | MacDatePicker | Result |
| :--- | ---: | ---: | :--- |
| Sample app | 51&nbsp;KB | 727&nbsp;KB | $\color{red}{\textsf{▼▼}}$&nbsp;native is smaller by 676&nbsp;KB |

Sizes are as Finder shows them: 1 KB is 1,000 bytes and 1 MB is 1,000 KB. The native control is part of AppKit and adds no bytes to an app.

### Extensions

One line per extension turned on alone, against the native control without it. The code of every extension is in the package whether it is on or not, so an extension costs time, not bytes.

In the graphical style:

| Extension | Native | MacDatePicker | Result |
| :--- | ---: | ---: | :--- |
| `minuteInterval` | 2.836&nbsp;ms | 2.091&nbsp;ms | $\color{green}{\textsf{▲}}$&nbsp;1.36×&nbsp;faster |
| `canSelectDate` | 2.776&nbsp;ms | 2.009&nbsp;ms | $\color{green}{\textsf{▲}}$&nbsp;1.38×&nbsp;faster |
| `dayMark` | 3.129&nbsp;ms | 2.798&nbsp;ms | $\color{green}{\textsf{▲}}$&nbsp;1.12×&nbsp;faster |
| `allowsMonthYearJump` | 2.754&nbsp;ms | 2.092&nbsp;ms | $\color{green}{\textsf{▲}}$&nbsp;1.32×&nbsp;faster |
| `selectionKind:`<br />`optionalDate` | 3.155&nbsp;ms | 2.239&nbsp;ms | $\color{green}{\textsf{▲}}$&nbsp;1.41×&nbsp;faster |
| `selectionKind:`<br />`multipleDates` | 3.899&nbsp;ms | 2.363&nbsp;ms | $\color{green}{\textsf{▲}}$&nbsp;1.65×&nbsp;faster |
| `selectionKind:`<br />`weekOfYear` | 3.165&nbsp;ms | 2.572&nbsp;ms | $\color{green}{\textsf{▲}}$&nbsp;1.23×&nbsp;faster |

In the text field style:

| Extension | Native | MacDatePicker | Result |
| :--- | ---: | ---: | :--- |
| `fieldFormat` | 2.789&nbsp;ms | 1.027&nbsp;ms | $\color{green}{\textsf{▲▲}}$&nbsp;2.7×&nbsp;faster |
| `selectionKind:`<br />`optionalDate` | 2.693&nbsp;ms | 0.932&nbsp;ms | $\color{green}{\textsf{▲▲}}$&nbsp;2.9×&nbsp;faster |
| `selectionKind:`<br />`duration` | 2.766&nbsp;ms | 0.524&nbsp;ms | $\color{green}{\textsf{▲▲}}$&nbsp;5.3×&nbsp;faster |

### Hit targets

The controls a pointer acts on (buttons, steppers, pop-up buttons), as assistive technology reports them, and the smallest of them.

| Style | Native | Smallest | MacDatePicker | Smallest |
| :--- | ---: | ---: | ---: | ---: |
| graphical | 3 | not reported | 46 | 28 × 28 pt |
| text field | 3 | 20 × 10 pt | 8 | 16 × 16 pt |

The counts are no score. The native control reports its whole calendar as a few controls, and MacDatePicker reports each day as one, so a higher count means that a pointer and assistive technology reach more parts by name.

### Accessibility elements

| Style | Native | MacDatePicker |
| :--- | ---: | ---: |
| graphical | 4 | 47 |
| text field | 4 | 9 |

These counts are no score either. The native control is one element for its whole calendar; MacDatePicker gives each day, each segment of the field and the clock its own element, which is finer reach for assistive technology, not more of the same thing.
<!-- measurements:end -->

<br />

## Limitations

- macOS 27 or later only. There is no iOS version, and none is planned.
- The package has no release yet.
- It has no dependency and no colour or font of its own: every colour, font and word is the
  system's.
- A capability the native control lacks is off until you turn it on, except Copy, Paste and Cut.
- The graphical style is larger than the native one, and a disabled control dims as a whole,
  where the native one dims only its title.
- A test reads what assistive technology reaches from the window down. What VoiceOver says on a
  real screen, and the tree under a SwiftUI host, have no automated test.

<br />

## License

[MIT](LICENSE) © 2026 Marton Paulo.
