<div align="center">

# MacDatePicker

Drop-in date and time picker for macOS: the native control's parameters and behaviour with an iOS-style month grid. SwiftUI and AppKit, no dependencies.

[![Validate](https://img.shields.io/github/actions/workflow/status/martonpaulo/MacDatePicker/validate.yml?branch=main&style=flat&labelColor=30363d&label=validate)](https://github.com/martonpaulo/MacDatePicker/actions/workflows/validate.yml)

[![Swift 6.4](https://img.shields.io/badge/Swift-6.4-0a66c8?style=flat&labelColor=30363d)](https://swift.org/)

</div>

MacDatePicker is a Swift package with one component, for a developer who finds the native graphical
date picker of macOS ugly. **It changes only the look.** The typing field stays the native
`NSDatePicker` field, in a capsule shape. The month grid opens in a native popover, in the look of
the iOS calendar.

**The control is not written yet.** The package builds and its two targets are in place. The rules
below are what the work follows, and [`docs/product.md`](docs/product.md) is their source.

---

<br />

## 🌱 Quick Start

Xcode 27.2 with Swift 6.4, and SwiftLint 0.65.1.

```bash
git clone https://github.com/martonpaulo/MacDatePicker.git && cd MacDatePicker && make check
```

<br />

## 🛠 Commands

| Command | What it does |
| :--- | :--- |
| `make check` | Runs build, lint, tests and the repository checks; the gate before every commit. |
| `make build` | Builds the package and fails on any warning. |
| `make test` | Runs the Swift Testing suites. |
| `make lint` | Runs SwiftLint and swift-format lint without changing files. |
| `make format` | Rewrites the sources with swift-format. |
| `make demo` | Opens the demo app: every style and capability beside the native control. |
| `make validate` | Checks the repository's invariants, text and links; needs no compiler. |
| `make measure` | Measures the control against the native one on a Mac into `docs/measurements.json`; `make measure-readme` writes the README section from it. |
| `make clean` | Removes the build folders. |

On Linux, `make build test` builds and tests the date rules alone.

---

<br />

## What the control follows

Three rules decide every part of the control.

| Rule | Meaning |
| :--- | :--- |
| Parameter parity | It exposes exactly the native picker's parameters, with the same names and defaults: every SwiftUI `DatePicker` initializer, and every public `NSDatePicker` property and delegate method. No extra option and no missing one. |
| Environment parity | It reacts to every SwiftUI environment value and modifier the native control reacts to, such as `controlSize`, `disabled`, `tint`, `locale`, `calendar`, `timeZone`, `layoutDirection`, `colorScheme`, `labelsHidden`, `font`, focus and `help`, and to the accessibility settings. |
| Native layout | Spacing, sizes, alignment and arrangement come from the system's own metrics for each control size. |

<br />

## Targets

| Target | Holds | Builds on |
| :--- | :--- | :--- |
| `MacDatePickerKit` | The date rules: the month grid's arithmetic, ranges, steps and validation. It imports only Foundation. | macOS and Linux |
| `MacDatePicker` | The control: an AppKit control and its SwiftUI wrapper. | macOS |

---

<br />

## Limitations

- The control is not written yet, and the package has no release.
- macOS 27 or later only. There is no iOS version, and none is planned.
- It adds no control, field or option that the native date picker lacks.

<br />

## License

[MIT](LICENSE) © 2026 Marton Paulo.
