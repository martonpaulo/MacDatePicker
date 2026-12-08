<div align="center">

# MacDatePicker

Drop-in date and time picker for macOS: the native control's parameters and behaviour with an iOS-style month grid. SwiftUI and AppKit, no dependencies.

[![Validate](https://img.shields.io/github/actions/workflow/status/martonpaulo/MacDatePicker/validate.yml?branch=main&style=flat&labelColor=30363d&label=validate)](https://github.com/martonpaulo/MacDatePicker/actions/workflows/validate.yml)

[![Swift 6.4](https://img.shields.io/badge/Swift-6.4-0a66c8?style=flat&labelColor=30363d)](https://swift.org/)

</div>

MacDatePicker is a Swift package with one component, for a developer who uses the native date
picker of macOS and wants a better month grid. **It changes the look, not the behaviour.**

- `MacDatePickerControl` has every property of `NSDatePicker`, with the same names, types and
  defaults. `MacDatePicker` has every initializer of SwiftUI's `DatePicker`.
- The text styles stay an editable field with a stepper, as on the Mac. The month grid is drawn in
  the look of the iOS calendar: each day a circle, the selection in the accent colour.
- Every word comes from a Foundation formatter, in the person's locale and calendar.
- With no extension turned on, it behaves as the native control.

---

<br />

## Usage

### SwiftUI

Change `DatePicker` to `MacDatePicker` and `datePickerStyle(_:)` to `macDatePickerStyle(_:)`:

```swift
import MacDatePicker
import SwiftUI

struct EventForm: View {
    @State private var start = Date.now

    var body: some View {
        MacDatePicker("Start", selection: $start, displayedComponents: [.date, .hourAndMinute])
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

The target, the action, the delegate and the Cocoa bindings work as they do for `NSDatePicker`.

<br />

## Installation

macOS 27 or later, Swift 6.4 (Xcode 27).

In Xcode, choose File > Add Package Dependencies and enter
`https://github.com/martonpaulo/MacDatePicker`. In a `Package.swift`:

```swift
.package(url: "https://github.com/martonpaulo/MacDatePicker", from: "0.1.0"),
```

Then add the `MacDatePicker` product to your target. The package has no release yet, so until
`0.1.0` exists, depend on the `main` branch.

---

<br />

## Capabilities

Beyond the native control, each capability is a parameter with a default that turns it off, so a
plain replacement changes nothing. Copy, Paste and Cut are the one exception: on by default, they
change nothing until the person uses them.

| Capability | AppKit | SwiftUI | Default |
| :--- | :--- | :--- | :--- |
| Month and year jump | `allowsMonthYearJump` | `macDatePickerMonthYearJump(_:)` | off |
| A date that can be absent | `selectionKind = .optionalDate`, `selectedDate` | a `Binding<Date?>` | off |
| Several days | `selectionKind = .multipleDates`, `selectedDates` | `MacMultiDatePicker` | off |
| A whole week | `selectionKind = .weekOfYear`, `selectedWeekOfYear` | `MacDatePicker(weekOfYear:)` | off |
| Unavailable days | `canSelectDate` | `macDatePickerSelectableDates(_:)` | off |
| Marks on days | `dayMark`, `reloadDayMarks(for:)` | `macDatePickerDayMarks(_:)` | off |
| Minute interval | `minuteInterval`, `roundsToMinuteInterval` | `macDatePickerMinuteInterval(_:rounds:)` | off (1 minute) |
| Field format | `fieldFormat` | `macDatePickerFieldFormat(_:)` | off (the native layout) |
| Selected segment of the field | `selectedElement`, `selectedElementDidChange` | `macDatePickerSelectedElement(_:)` | none set |
| Copy, Paste and Cut | `allowsCopyAndPaste` | `macDatePickerCopyAndPaste(_:)` | **on** |

SwiftUI also gets what `DatePicker` lacks and `NSDatePicker` has: the seconds
(`macDatePickerSeconds(_:)`), the bezel, the border, the background and the text colour
(`macDatePickerBezeled(_:)`, `macDatePickerBordered(_:)`, `macDatePickerBackground(_:)`,
`macDatePickerTextColor(_:)`).

The DocC catalog in `Sources/MacDatePicker/MacDatePicker.docc` has one article per capability, a
getting-started article and the member-by-member mapping from the native control.

<br />

## Size

The native control is part of AppKit, so it adds nothing to an app. MacDatePicker adds its own
compiled code to every app that links it; `make measure-size` measures how much.

---

<br />

## 🛠 Commands

Xcode 27.2 with Swift 6.4, and SwiftLint 0.65.1.

```bash
git clone https://github.com/martonpaulo/MacDatePicker.git && cd MacDatePicker && make check
```

| Command | What it does |
| :--- | :--- |
| `make check` | Runs build, lint, tests, the documentation build and the repository checks; the gate before every commit. |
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

## Limitations

- macOS 27 or later only. There is no iOS version, and none is planned.
- The package has no release yet.
- No automated test of assistive technology exists; the evidence is the view code.

<br />

## License

[MIT](LICENSE) © 2026 Marton Paulo.
