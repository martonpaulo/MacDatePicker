# Contributing to MacDatePicker

Read [`docs/product.md`](docs/product.md) first: it says what belongs in the package and what never
does. A change that adds a control, a field or an option the native date picker lacks is out of
scope.

## Where code goes

| Path | Holds |
| :--- | :--- |
| `Sources/MacDatePickerKit` | The date rules. It imports only Foundation, so it builds and tests on Linux. |
| `Sources/MacDatePicker` | The control, on AppKit and SwiftUI. It needs macOS. |
| `Sources/MacDatePickerDemo` | The demo app. It is no product, so an app that uses the package never builds it. |
| `Tests/` | One Swift Testing target for each of the two. |

## The demo app

`make demo` opens one window that shows every style and capability, in AppKit and in SwiftUI, with
the native `NSDatePicker` or `DatePicker` beside MacDatePicker's control under the same settings.
The sidebar chooses a section, and the Debug menu changes the appearance, the locale and the layout
direction with no relaunch. A change to the control adds or updates its row there. The demo takes
its sizes, colours and fonts from the system, and keeps its own words in `DemoText.swift`.
`make demo-check`, a part of `make check`, builds the same window without showing it and draws each
section to a PNG file under `.scratch/demo/`: look at those pictures after a change to a view.

## Before you open a pull request

Run `make check`. It builds with warnings as errors, lints, runs the tests and checks the
repository's invariants. The commands are in the [README](README.md#-commands).

Write commit subjects as [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/),
such as `fix: keep the selection when the month changes`.
