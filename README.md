<!-- header:start: written by readme_header.py from product.json; never edit by hand -->

<div align="center">

<img src="design/social-card.jpg" width="100%" alt="MacDatePicker. A better month grid for Mac apps. Beside the promise, a month grid of December 2026 with the 17th selected in a filled purple circle.">

# MacDatePicker

Drop-in date and time picker for macOS: the native control's parameters and behaviour with an iOS-style month grid. SwiftUI and AppKit, no dependencies.

<a href="https://swiftpackageindex.com/martonpaulo/MacDatePicker"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/header/swift-package-index-dark.svg"><img src="docs/readme/header/swift-package-index-light.svg" height="66" align="middle" alt="Available in the Swift Package Index"></picture></a> &nbsp; <a href="https://swiftpackageindex.com/martonpaulo/MacDatePicker/documentation/macdatepicker"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/header/documentation-dark.svg"><img src="docs/readme/header/documentation-light.svg" height="56" align="middle" alt="Read the Documentation"></picture></a>

<a href="https://github.com/martonpaulo/MacDatePicker/releases"><img src="https://img.shields.io/github/v/release/martonpaulo/MacDatePicker?label=version&amp;style=flat&amp;labelColor=30363d&amp;color=5a31cc" height="20" alt="version"></a>
<a href="https://github.com/martonpaulo/MacDatePicker/releases"><img src="https://img.shields.io/github/release-date/martonpaulo/MacDatePicker?label=released&amp;style=flat&amp;labelColor=30363d&amp;color=5a31cc" height="20" alt="released"></a>
<a href="https://swiftpackageindex.com/martonpaulo/MacDatePicker"><img src="https://img.shields.io/badge/Swift-6.3%20%7C%206.4-5a31cc?style=flat&amp;labelColor=30363d" height="20" alt="Swift 6.3 | 6.4"></a>

<a href="https://github.com/martonpaulo/MacDatePicker/actions/workflows/validate.yml"><img src="https://img.shields.io/github/actions/workflow/status/martonpaulo/MacDatePicker/validate.yml?branch=main&amp;style=flat&amp;labelColor=30363d&amp;label=validate" height="20" alt="validate"></a>

</div>

<!-- header:end -->

MacDatePicker is a Swift package with one component, for a developer who uses the native date
picker of macOS and wants a better month grid. **It changes the look, not the behaviour.**

- `MacDatePickerControl` has every property of `NSDatePicker`, with the same names, types and
  defaults. `MacDatePicker` has every initializer of SwiftUI's `DatePicker`.
- The text styles stay an editable field with a stepper, with the look of the native text field, and
  the stepper moves inside the field in a grouped form. The month grid is drawn in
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

macOS 26 or later, on Apple silicon or Intel, and Swift 6.3 or later.

In Xcode, choose File > Add Package Dependencies and enter
`https://github.com/martonpaulo/MacDatePicker`. In a `Package.swift`:

```swift
.package(
    url: "https://github.com/martonpaulo/MacDatePicker",
    from: "1.0.0"
),
```

Then add the `MacDatePicker` product to your target.

The package is also listed on the [Swift Package Index](https://swiftpackageindex.com/martonpaulo/MacDatePicker), which shows its releases, the Swift versions and platforms it builds on, and its documentation. Installing from the index uses the same URL.

---

<br />

## Gallery

In each picture, the native control is at the left and MacDatePicker at the right, under the same
settings.

**The text styles**

<img src="docs/readme/styles-light.png" width="560" alt="The field and the field with a stepper of the native picker, and the same two styles of MacDatePicker, with the same date and time, in the look of a native text field.">

**Date and time**

<img src="docs/readme/clock-light.png" width="560" alt="The native graphical picker with its month and its clock, and MacDatePicker with the same date and time: the month grid and a clock on one surface.">

**A range of days**

<img src="docs/readme/range-light.png" width="560" alt="The native picker in range mode with a run of days marked, and MacDatePicker with the same range: the days of the range joined by a band of the accent colour.">

**A right-to-left language and another calendar**

<img src="docs/readme/right-to-left-light.png" width="560" alt="Both pickers in Arabic with the Islamic calendar: the days run from the right, the arrows of the month are mirrored, and the words and digits come from the locale.">
<br />

## Capabilities

Beyond the native control, each capability is a parameter with a default that turns it off. Two are
on by default: the month and year jump of the calendar's title, and Copy, Paste and Cut, which
change nothing until the person uses them.

| Capability | AppKit, then SwiftUI |
| :--- | :--- |
| Month and year jump, **on** by default | `allowsMonthYearJump`<br />`macDatePickerMonthYearJump(_:)` |
| Visible month, the selection's month by default | `visibleDateComponents`, `visibleDateComponentsDidChange`<br />`macDatePickerVisibleDateComponents(_:)` |
| A date that can be absent | `selectionKind = .optionalDate`, `selectedDate`<br />a `Binding<Date?>` |
| A click on the selected day clears an absent-able date | `allowsDeselectingDate`<br />`macDatePickerDateDeselection(_:)` |
| Several days | `selectionKind = .multipleDates`, `selectedDates`<br />`MacMultiDatePicker` |
| A whole week | `selectionKind = .weekOfYear`, `selectedWeekOfYear`<br />`MacDatePicker(weekOfYear:)` |
| Unavailable days | `canSelectDate`<br />`macDatePickerSelectableDates(_:)` |
| Marks on days | `dayMark`, `reloadDayMarks(for:)`<br />`macDatePickerDayMarks(_:)` |
| Minute interval, 1 minute by default | `minuteInterval`, `roundsToMinuteInterval`<br />`macDatePickerMinuteInterval(_:rounds:)` |
| A length of time | `selectionKind = .duration`, `duration`, `maxDuration`<br />`MacDatePicker(duration:)` |
| Field format, the locale's own with a two-digit day and month by default | `fieldFormat`<br />`macDatePickerFieldFormat(_:)` |
| Selected segment of the field, the first segment in reading order by default | `selectedElement`, `selectedElementDidChange`<br />`macDatePickerSelectedElement(_:)` |
| Copy, Paste and Cut, **on** by default | `allowsCopyAndPaste`<br />`macDatePickerCopyAndPaste(_:)` |
| Undo and Redo of the person's changes | `allowsUndo`<br />`macDatePickerUndo(_:)` |

### How the capabilities look

MacDatePicker alone: the native control of macOS has none of these.

<img src="docs/readme/capabilities-light.png" width="560" alt="Three months of MacDatePicker side by side: one with several separate days selected and a dot or a star under some days, one with the weekends dimmed as unavailable, and one with the month and year jump off, so its title is plain text.">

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

Read it online on the [Swift Package Index](https://swiftpackageindex.com/martonpaulo/MacDatePicker/documentation/macdatepicker), built from the latest release.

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

Measured on macOS 27.0.1 with Xcode 27.2, at commit `98e093d`. `make measure` writes the numbers to [`docs/measurements.json`](docs/measurements.json), and this section is generated from that file. Every extension is as it is by default unless a row names one: off, except the month and year jump.

### Speed

| Case | Style | Native | MacDatePicker | Result |
| :--- | :--- | ---: | ---: | :--- |
| a new date, redrawn | graphical | 3.982&nbsp;ms | 3.147&nbsp;ms | ▲&nbsp;1.27×&nbsp;faster |
| a new date, redrawn | text field | 6.923&nbsp;ms | 1.091&nbsp;ms | ▲▲&nbsp;6.3×&nbsp;faster |

▲ MacDatePicker is better, – about the same, ▼ the native control is better; two triangles mean a factor of 2 or more, and the words after a mark say the same. Times are in milliseconds (ms). A factor is the slower time divided by the faster one, taken before rounding. Each time is measured in five blocks of rounds, and two times are «about the same» when they differ by less than the blocks of that row differ among themselves: at most 65% in this run.

### Size

| Measure | Native | MacDatePicker | Result |
| :--- | ---: | ---: | :--- |
| Sample app | 51&nbsp;KB | 823&nbsp;KB | ▼▼&nbsp;native is smaller by 772&nbsp;KB |

Sizes are as Finder shows them: 1 KB is 1,000 bytes and 1 MB is 1,000 KB. The native control is part of AppKit and adds no bytes to an app.

### Extensions

One line per extension turned on alone, against the native control without it. The code of every extension is in the package whether it is on or not, so an extension costs time, not bytes.

In the graphical style:

| Extension | Native | MacDatePicker | Result |
| :--- | ---: | ---: | :--- |
| `minuteInterval` | 2.295&nbsp;ms | 1.617&nbsp;ms | ▲&nbsp;1.42×&nbsp;faster |
| `canSelectDate` | 2.083&nbsp;ms | 1.491&nbsp;ms | ▲&nbsp;1.40×&nbsp;faster |
| `dayMark` | 2.175&nbsp;ms | 1.947&nbsp;ms | –&nbsp;about&nbsp;the&nbsp;same |
| `allowsMonthYearJump` | 2.222&nbsp;ms | 1.582&nbsp;ms | ▲&nbsp;1.40×&nbsp;faster |
| `selectionKind:`<br />`optionalDate` | 2.413&nbsp;ms | 1.706&nbsp;ms | ▲&nbsp;1.41×&nbsp;faster |
| `selectionKind:`<br />`multipleDates` | 2.308&nbsp;ms | 1.149&nbsp;ms | ▲▲&nbsp;2.0×&nbsp;faster |
| `selectionKind:`<br />`weekOfYear` | 2.245&nbsp;ms | 1.909&nbsp;ms | –&nbsp;about&nbsp;the&nbsp;same |

In the text field style:

| Extension | Native | MacDatePicker | Result |
| :--- | ---: | ---: | :--- |
| `fieldFormat` | 7.506&nbsp;ms | 1.177&nbsp;ms | ▲▲&nbsp;6.4×&nbsp;faster |
| `selectionKind:`<br />`optionalDate` | 7.040&nbsp;ms | 1.112&nbsp;ms | ▲▲&nbsp;6.3×&nbsp;faster |
| `selectionKind:`<br />`duration` | 7.819&nbsp;ms | 0.812&nbsp;ms | ▲▲&nbsp;9.6×&nbsp;faster |

### Hit targets

The controls a pointer acts on (buttons, steppers, pop-up buttons), as assistive technology reports them, and the smallest of them.

| Style | Native | Smallest | MacDatePicker | Smallest |
| :--- | ---: | ---: | ---: | ---: |
| graphical | 3 | not reported | 51 | 28 × 28 pt |
| text field | 3 | 20 × 10 pt | 8 | 16.2246 × 16 pt |
| graphical, month and year jump | 3 | not reported | 51 | 28 × 28 pt |

The counts are no score. The native control reports its whole calendar as a few controls, and MacDatePicker reports each day as one, so a higher count means that a pointer and assistive technology reach more parts by name.

### Accessibility elements

| Style | Native | MacDatePicker |
| :--- | ---: | ---: |
| graphical | 4 | 53 |
| text field | 4 | 9 |

These counts are no score either. The native control is one element for its whole calendar; MacDatePicker gives each day, each segment of the field and the clock its own element, which is finer reach for assistive technology, not more of the same thing.
<!-- measurements:end -->

<br />

## Limitations

- macOS 26 or later only. There is no iOS version, and none is planned.
- On macOS 26 the control has every capability it has on macOS 27. Four tests compare with the
  native controls on macOS 27 alone, because macOS 26 draws, places or reports those differently.
  In dark, the box of the field is as light there as the native text field of macOS 26
  ([#191](https://github.com/martonpaulo/MacDatePicker/issues/191)).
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
