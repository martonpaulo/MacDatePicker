# Contributing to MacDatePicker

Read [`docs/product.md`](docs/product.md) first: it says what belongs in the package and what never
does. A change that adds a control, a field or an option the native date picker lacks is out of
scope.

## Where code goes

| Path | Holds |
| :--- | :--- |
| `Sources/MacDatePickerKit` | The date rules. It imports only Foundation, so it builds and tests on Linux. |
| `Sources/MacDatePicker` | The control, on AppKit and SwiftUI. It needs macOS. |
| `Tests/` | One Swift Testing target for each of the two. |

## Before you open a pull request

Run `make check`. It builds with warnings as errors, lints, runs the tests and checks the
repository's invariants. The commands are in the [README](README.md#-commands).

Write commit subjects as [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/),
such as `fix: keep the selection when the month changes`.
