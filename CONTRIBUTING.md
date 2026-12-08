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

## Comparisons with the native control

Every comparison puts the native control first and MacDatePicker second: a table's columns, a
sentence, a row of the demo app, a picture with both (owner, 2026-12-08).

- A table of a like-for-like measure, such as a time or a size, reads `Native`, then
  `MacDatePicker`, then one `Result` column. The result is in words a reader takes in at a glance,
  never a bare ratio: `2.8× faster`, `1.13× slower`, `about the same`, `native is smaller by N
  bytes`. A factor is the slower value divided by the faster one. «About the same» is for two
  values closer than the measured spread, and the text under the table says what that spread is.
- A `Result` cell starts with a mark and keeps its words: 🟢 MacDatePicker is better, ⚪ about the
  same, 🔴 the native control is better. The mark never carries the meaning alone, and a legend of
  one line stands under the first table. These three marks, in generated comparison tables, are
  the one use of an emoji as a status in this repository's documents.
- A count that is no score, such as the hit targets and the accessibility elements, has no
  `Result` and no mark. A sentence under its table says what the count means.
- The numbers come from `make measure` and are written by `make measure-readme`, never by hand.
  `scripts/test_measurements.py` checks the order of the columns, the marks and the edge of
  «about the same».

## Before you open a pull request

Run `make check`. It builds with warnings as errors, lints, runs the tests and checks the
repository's invariants. The commands are in the [README](README.md#-commands).

Write commit subjects as [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/),
such as `fix: keep the selection when the month changes`.
