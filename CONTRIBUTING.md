# Contributing to MacDatePicker

Read [`docs/product.md`](docs/product.md) first: it says what belongs in the package and what never
does. A change that adds a control, a field or an option outside the three kinds of capability it
defines is out of scope.

## Where code goes

| Path | Holds |
| :--- | :--- |
| `Sources/MacDatePickerKit` | The date rules. It imports only Foundation, so it builds and tests on Linux. |
| `Sources/MacDatePicker` | The control, on AppKit and SwiftUI. It needs macOS. |
| `Tools/` | A package of its own for the demo app and the measurement tools. The released manifest does not name it, so an app that uses the package never builds it. |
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
  never a bare ratio: `2.8× faster`, `1.13× slower`, `about the same`, `native is smaller by 731
  KB`. A factor is the slower value divided by the faster one, taken from the measured values and
  never from the rounded ones. «About the same» is for two
  values closer than the measured spread, and the text under the table says what that spread is.
- A `Result` cell starts with a mark and keeps its words (owner, 2026-12-08): `▲` MacDatePicker
  is better, `–` about the same, `▼` the native control is better, and two triangles from a
  factor of 2.0 of the measured values (for a size, the larger divided by the smaller). The mark
  never carries the meaning alone, and a legend of one line stands under the first table.
- Colour is in `README.md` only, where GitHub draws `$\color{green}{\textsf{▲▲}}$` in green and
  the `▼` form in red, with the words outside it as plain text. Any other reader shows that
  expression as written, so every other surface takes the plain triangles
  (`measurements.py render --plain`).
- A table shows units a reader takes in at a glance (owner, 2026-12-08): a time in milliseconds
  with three decimals, `1.108 ms`, one unit for the whole table; a size in decimal kilobytes,
  `51 KB`, or megabytes with one decimal from 1,000,000 bytes up, as Finder shows it, with
  «1 KB is 1,000 bytes» said once under the table. `docs/measurements.json` keeps nanoseconds and
  bytes. The size budget, 786,432 bytes in [`docs/product.md`](docs/product.md) and
  `scripts/size_check.sh`, stays in bytes: it is a gate value for maintainers, not reader copy.
- The rules of marks, units and a page that reads with no sideways scrolling («readable on the
  page») are being added to the `bench-project-standards` skill's
  `references/public-surface-style.md`, which owns them once it lands; the three items above then
  become a link ([#72](https://github.com/martonpaulo/MacDatePicker/issues/72)).
- A count that is no score, such as the hit targets and the accessibility elements, has no
  `Result` and no mark. A sentence under its table says what the count means.
- The numbers come from `make measure` and are written by `make measure-readme`, never by hand.
  `scripts/test_measurements.py` checks the order of the columns, the marks with and without
  colour, the units and the edge of «about the same».

## Before you open a pull request

Run `make check`. It builds with warnings as errors, lints, runs the tests, draws the demo app,
builds the documentation, checks the repository's invariants, and runs the speed and size checks. The commands are in the [README](README.md#-commands).

Write commit subjects as [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/),
such as `fix: keep the selection when the month changes`.
