# Architecture and patterns

Type: reference

How the package is laid out, the patterns its code repeats, and how to build and check it. What
the product is and never does is in [`product.md`](product.md).

## Contents

- [Targets](#targets)
- [Patterns](#patterns)
- [Build and validate](#build-and-validate)
- [Measurements](#measurements)
- [Releases](#releases)
- [Versions](#versions)

## Targets

| Target | Path | Holds | Imports | Builds on |
| :--- | :--- | :--- | :--- | :--- |
| `MacDatePickerKit` | `Sources/MacDatePickerKit` | The date rules: the month grid's arithmetic, ranges, steps and validation. | Foundation only | macOS and Linux |
| `MacDatePicker` | `Sources/MacDatePicker` | The control: an AppKit control and its SwiftUI wrapper. | AppKit, SwiftUI, `MacDatePickerKit` | macOS |
| `MacDatePickerDemo` | `Tools/Sources/MacDatePickerDemo` | The demo app: each capability beside the native control. A target of the nested package `Tools`, not of the released manifest. | AppKit, SwiftUI, `MacDatePicker` | macOS |
| `MacDatePickerMeasure`, `MeasureSampleNative`, `MeasureSampleMacDatePicker` | `Tools/Sources/` under each name | The tools of [Measurements](#measurements). Targets of the nested package `Tools`. | AppKit; the first and the third, `MacDatePicker` | macOS |

Each of the first two targets has one Swift Testing target beside it in `Tests/`. The library product is
`MacDatePicker`, and `MacDatePickerKit` is not a product.

## Patterns

- **A rule that needs no view lives in `MacDatePickerKit`.** The control target draws and wires, and
  decides nothing about dates. Guard: `scripts/import_check.py` fails when a file of the rules
  target, in any subfolder, imports anything but Foundation, in any form of an import
  ([#63](https://github.com/martonpaulo/MacDatePicker/issues/63)).
- **The control's product and targets exist only on a Mac, or when the Swift Package Index reads
  the manifest.** `Package.swift` declares them under one condition: `os(macOS)`, or the
  environment variable `SPI_PROCESSING` set. The index reads the manifest on Linux with that
  variable, so its page lists the `MacDatePicker` product; any other Linux build sees the rules
  alone ([#29](https://github.com/martonpaulo/MacDatePicker/issues/29)). Guard: the `rules` job of
  `.github/workflows/validate.yml`, which builds the rules alone and reads the manifest both
  ways.
- **The rules target keeps the nonisolated default, and the control target defaults to the main
  actor** (`.defaultIsolation(MainActor.self)`). Guard: the compiler.
- **No literal value outside the token layer.** `Sources/MacDatePicker/Tokens` has three levels:
  `PickerPrimitive` holds every number, `PickerStyle` gives a value its role (a colour, a font, a
  space, an opacity) from the system's semantic colours and text styles, and each view's `Metrics`
  composes those. A view holds no number, colour or font of its own, and a glyph is a system
  symbol. A constant of time or of a turn is a rule, read from `MacDatePickerKit`, such as
  `ClockFace.degreesPerTurn` and `MinuteInterval.minutesPerHour`; the stepper's sizes are read by
  the control size's name, never by a position in a list
  ([#65](https://github.com/martonpaulo/MacDatePicker/issues/65)). Guard: `TokenLayerTests` for
  the values, and `TextStyleTests` for the stepper at every control size; the levels themselves
  have no guard but review.
- **Every view of the control inherits `PickerPartView`** (created in code, origin at the top
  left), which owns the enabled, dimmed and bezel state and the surface: `surfacePath(cornerRadius:)`,
  `drawSurface(_:)` and `strokeOutline(_:)`. A view adds only what its own change stops
  ([#65](https://github.com/martonpaulo/MacDatePicker/issues/65)). Guard: `scripts/validate.sh` fails
  when a class of the control target other than `PickerPartView` inherits `NSView`; one owner of
  the state and the surface has review alone, with the duplicates check of `scripts/dry_check.py`,
  which finds a block three times, not twice.
- **The field of the text styles reads its rule through `FieldSource`.** `DateFieldView` holds the
  measuring, the drawing, the keys, the typing state and the accessibility once, and each rule it
  shows gives a source: `DateFieldSource` for a date and `DurationFieldSource` for a length of time
  ([#7](https://github.com/martonpaulo/MacDatePicker/issues/7)). The owner gives the view its
  source, and the view tells it each change through one `onChange` with a `FieldValue`, a date
  or a length of time ([#65](https://github.com/martonpaulo/MacDatePicker/issues/65)). A second
  field view is never written. Guard: `scripts/validate.sh` fails when a `DateFieldView` file
  makes a rule or a source, or calls a function of `DateFieldEditing`, `DateFieldSegments` or
  `DurationField`.
- **SwiftUI stays in `Sources/MacDatePicker/SwiftUI/`.** The AppKit control, its views and its
  tokens import AppKit alone, so the two could become separate products. Guard:
  `scripts/validate.sh` fails when another file imports SwiftUI
  ([#65](https://github.com/martonpaulo/MacDatePicker/issues/65)).
- **One Xcode version.** `XCODE_VERSION` in `.github/workflows/validate.yml` owns it, and the
  Linux job's container is the swift.org image of the same Swift. Guard: `scripts/validate.sh`
  fails when `measure.yml`, the README or this page names another Xcode version
  ([#65](https://github.com/martonpaulo/MacDatePicker/issues/65)).
- **Every warning is an error, in the project's own gate only.** `make build` and `make test`
  pass `-warnings-as-errors` to the compiler, the nested package `Tools` sets
  `.treatAllWarnings(as: .error)`, and `scripts/fail-on-warnings.sh` fails on a warning the
  compiler still prints. The released manifest does not set it, so an app that vendors the
  package keeps building when a newer SDK adds a warning
  ([#48](https://github.com/martonpaulo/MacDatePicker/issues/48)). Guard: `make build` and
  `make test`.
- **The released manifest declares the library alone.** `Package.swift` holds the two library
  targets and their tests. The demo app and the measurement tools are the package `Tools`, which
  depends on the root by path; `make demo`, `make demo-check`, `make measure` and `make size`
  build it in `$(SWIFT_SCRATCH)/tools`
  ([#48](https://github.com/martonpaulo/MacDatePicker/issues/48)).
- **No dependency and no bundled asset.** Guard: `scripts/validate.sh` fails on a `.package(` or a
  `resources:` in `Package.swift`.
- **Tests use Swift Testing** (`import Testing`), never XCTest. Guard: review.
- **Every `swift` sample of the README and the DocC catalog has a copy in
  `DocumentationExampleTests`**, so the compiler checks it. Guard: `scripts/doc_examples_check.py`
  in `make validate` ([#56](https://github.com/martonpaulo/MacDatePicker/issues/56)).
- **The public surface changes only on purpose.** `docs/public-symbols.txt` lists each public and
  open symbol of the module `MacDatePicker` with its declaration. Guard:
  `scripts/public_symbols.py check`, run by `make docs` on the symbol graphs it writes; a change
  that is meant writes the list again with `scripts/public_symbols.py write`
  ([#54](https://github.com/martonpaulo/MacDatePicker/issues/54)).
- **Every public symbol has a documentation comment.** A symbol with none passes only when it
  overrides a member, implements a documented requirement of a protocol, or was written by the
  compiler. Guard: the same `scripts/public_symbols.py check`, which reads `docComment` in the
  symbol graphs ([#163](https://github.com/martonpaulo/MacDatePicker/issues/163)).

A change that would break one of these, or set a new one, stops and asks the owner first.

## Build and validate

| Command | When |
| :--- | :--- |
| `make validate` | On every change: the invariants and the text checks, in seconds, with no compiler. |
| `make check` | Before every commit: build, lint, tests, the demo app's self-check, the DocC build (`make docs`: a warning in the catalog fails, the known warnings in the Swift sources may only go down, and the public symbols must match `docs/public-symbols.txt`), `make validate`, then `make speed` and `make size`. |

The Validate workflow runs the same targets. It runs `make validate` for every push. For a push
that changes Swift inputs, it also runs `make build test` on Linux and `make check` on a Mac. On
macOS 26, the minimum, it runs both suites on Apple silicon and on Intel, built there by the pinned
Xcode ([#191](https://github.com/martonpaulo/MacDatePicker/issues/191)).

## Measurements

The README's numbers against the native control come from `make measure`, on a Mac
([#15](https://github.com/martonpaulo/MacDatePicker/issues/15)). Every extension is as it is by default unless a
line names one.

| Part | Path | Does |
| :--- | :--- | :--- |
| Measurement tools | `Tools/Sources/MacDatePickerMeasure`, `Tools/Sources/MeasureSampleNative`, `Tools/Sources/MeasureSampleMacDatePicker` | Three executables of the nested package `Tools`, as the demo app. `MacDatePickerMeasure` reads both controls by their public API: the time of a change and its redraw, one line per extension, the controls a pointer acts on, and the accessibility elements. The two sample apps are one window that differs only in its date picker. `make build` compiles them, so `make check` does. |
| Runner | `scripts/measure.sh` | Builds and runs one measure (`make measure-speed`, `measure-size`, `measure-extensions`, `measure-targets`, `measure-accessibility`) into a JSON part, or all of them (`make measure`) into `docs/measurements.json`. `make size-report` prints the segments and sections of the sample app with MacDatePicker beside its growth. |
| Report | `scripts/measurements.py` | Checks the format, writes the README section between its markers (`make measure-readme`) and fails when it is stale (`make measure-check`, part of `make validate`). Tested by `scripts/test_measurements.py`. |

How each number is read:

- A time is the median of 300 rounds of one change and its redraw into a bitmap, with no window.
  The rounds alternate between MacDatePicker and the native control, so a busy
  moment of the Mac reaches both.
- `make speed`, the gate of the Speed limit, is simpler: the means of 300 rounds that each time
  both controls, the one timed first changing each round, and the mean time to make a control
  in a text style against a native one, over 300 rounds that make one of each
  ([#61](https://github.com/martonpaulo/MacDatePicker/issues/61),
  [#146](https://github.com/martonpaulo/MacDatePicker/issues/146)). It fails unless its six
  `speed:` lines are printed ([#57](https://github.com/martonpaulo/MacDatePicker/issues/57)).
- A size is the bytes of the sample app's executable in a release build with every symbol stripped.
- The README section reads the native control first, then MacDatePicker, then a result in words,
  with each time in milliseconds and each size in decimal kilobytes or megabytes, as
  [`CONTRIBUTING.md`](../CONTRIBUTING.md#comparisons-with-the-native-control) defines. The file
  keeps the measured nanoseconds and bytes.
- A hit target and an accessibility element are what the control reports through
  `NSAccessibilityProtocol` from inside a window. A control that reports an empty frame counts and
  has no size. The hit targets have one more row, the graphical style with the month and year jump
  on, the one extension that adds controls for a pointer
  ([#159](https://github.com/martonpaulo/MacDatePicker/issues/159)).

The Measure workflow (`.github/workflows/measure.yml`) runs `make measure` on the macOS runner for a
push or a pull request that changes what it reads, the DocC articles excepted, and by hand. In it
and in the Validate workflow, a newer push to the same branch or pull request cancels the run in
progress ([#50](https://github.com/martonpaulo/MacDatePicker/issues/50)). It attaches
`docs/measurements.json` and the README with its section to the run, and commits nothing.

The same run draws the captures (`make captures`, the demo app's self-check): each section of the
demo app with the native control beside MacDatePicker, in both appearances, four locales and both
layout directions, with no window. They are attached to the run as `captures`. The README shows no
picture, so none is committed.

`docs/measurements.json` has one key per measure: `speed` and `extensions` (each case's `name`,
`style`, `ours_ns`, `native_ns` and `spread`, how far five blocks of the rounds disagree on the ratio of
the two times), `size` (`native_app_bytes` and `ours_app_bytes`),
`hit_targets` (per style, the `count` of each control and its `min_width` and `min_height`, absent
when no target reports a size) and
`accessibility` (per style, two counts), with `schema` and the `environment` they were measured in.

**Other projects' components.** `scripts/compare_size.sh <package id>` measures the growth of a
sample app with a component of another project, as `scripts/measure.sh size` measures
MacDatePicker's, with the size code both share in `scripts/lib/size.sh`
([#151](https://github.com/martonpaulo/MacDatePicker/issues/151)). `scripts/compare/packages.json`
names each package, its pinned commit and what its sample shows; the samples are beside it. The
Compare workflow (`.github/workflows/compare.yml`) runs it for every package, only when asked, and
attaches the merged numbers. `scripts/comparison.py` writes the table of
[`docs/comparisons/app-growth.md`](comparisons/app-growth.md) from the committed copy of that file,
and `make validate` fails when the two differ.

## Releases

A release is a signed tag `X.Y.Z` on `main` with its section of `CHANGELOG.md` and a GitHub
Release; `AGENTS.md` records the policy and who makes one
([#15](https://github.com/martonpaulo/MacDatePicker/issues/15)).

| Part | Path | Does |
| :--- | :--- | :--- |
| Checks | `scripts/release.py` | Fails unless the version is `MAJOR.MINOR.PATCH`, greater than every version tag, its commit on `main`, and `CHANGELOG.md` has its dated section with text, and no tracked document still calls the package unreleased ([#55](https://github.com/martonpaulo/MacDatePicker/issues/55)). It writes that section as the release notes, and makes no tag and no release. Its `tag` command fetches the pushed tag again and fails unless it is annotated, so a tag that the checkout left lightweight is never read. Tested by `scripts/test_release.py`, which rehearses the tag path with throwaway local tags ([#50](https://github.com/martonpaulo/MacDatePicker/issues/50)). |
| Rehearsal | `make release-check VERSION=X.Y.Z` | The same checks on a Mac or on Linux, before a tag exists: the notes come from `## [Unreleased]`. |
| Workflow | `.github/workflows/release.yml` | Started by hand with a version, a dry run with read access only: the checks, the whole Validate workflow as its gate, and the notes in the run's summary and attached. Started by the push of a tag `X.Y.Z`, the same checks and gate, then the tag's signature as GitHub verifies it, then the GitHub Release with the notes, from a checkout that keeps no credentials. |

The workflow never makes a tag or a commit: no signing key is stored on GitHub, so the signed tag
comes from the owner's Mac.

## Versions

Chosen on 2026-12-08, the newest stable of each, read from its official source; Xcode and Swift moved to 26.6 and 6.3.3 on 2027-01-02.

| Tool | Version | Where it is pinned |
| :--- | :--- | :--- |
| Swift tools (the anchor) | 6.3, the Swift of the newest Xcode for macOS 26, so an app that builds there can use the package ([#191](https://github.com/martonpaulo/MacDatePicker/issues/191)) | `Package.swift` and `Tools/Package.swift` |
| Xcode | 26.6, which carries Swift 6.3.3: the one Xcode of every place the package builds ([martonpaulo/workbench#3649](https://github.com/martonpaulo/workbench/issues/3649)) | `XCODE_VERSION` in `validate.yml`, `measure.yml` and `compare.yml` |
| Swift on Linux | 6.3.3, the `swift:6.3.3-noble` image | the `rules` job in `validate.yml` |
| SwiftLint | 0.65.1 | `SWIFTLINT_VERSION` in `validate.yml` |

The Linux image equals the Swift of the pinned Xcode. No file records the Swift version for both a Mac and Linux, so the two pins in
`validate.yml` change together.
