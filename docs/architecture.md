# Architecture and patterns

Type: reference

How the package is laid out, the patterns its code repeats, and how to build and check it. What
the product is and never does is in [`product.md`](product.md).

## Targets

| Target | Path | Holds | Imports | Builds on |
| :--- | :--- | :--- | :--- | :--- |
| `MacDatePickerKit` | `Sources/MacDatePickerKit` | The date rules: the month grid's arithmetic, ranges, steps and validation. | Foundation only | macOS and Linux |
| `MacDatePicker` | `Sources/MacDatePicker` | The control: an AppKit control and its SwiftUI wrapper. | AppKit, SwiftUI, `MacDatePickerKit` | macOS |
| `MacDatePickerDemo` | `Sources/MacDatePickerDemo` | The demo app: each capability beside the native control. An executable that is no product. | AppKit, SwiftUI, `MacDatePicker` | macOS |

Each of the first two targets has one Swift Testing target beside it in `Tests/`. The library product is
`MacDatePicker`, and `MacDatePickerKit` is not a product.

## Patterns

- **A rule that needs no view lives in `MacDatePickerKit`.** The control target draws and wires, and
  decides nothing about dates. Guard: `scripts/validate.sh` fails when the rules target imports
  anything but Foundation.
- **The control's targets exist only on a Mac.** `Package.swift` declares them inside
  `#if os(macOS)`, so a Linux build sees the rules alone. Guard: the `rules` job of
  `.github/workflows/validate.yml`.
- **The rules target keeps the nonisolated default, and the control target defaults to the main
  actor** (`.defaultIsolation(MainActor.self)`). Guard: the compiler.
- **No literal value outside the token layer.** `Sources/MacDatePicker/Tokens` has three levels:
  `PickerPrimitive` holds every number, `PickerStyle` gives a value its role (a colour, a font, a
  space, an opacity) from the system's semantic colours and text styles, and each view's `Metrics`
  composes those. A view holds no number, colour or font of its own, and a glyph is a system
  symbol. Guard: `TokenLayerTests`.
- **Every view of the control inherits `PickerPartView`** (created in code, origin at the top
  left), and a surface is drawn by `drawAsSurface()` alone. Guard: the duplicates check of
  `scripts/dry_check.py`.
- **Every warning is an error.** Each target sets `.treatAllWarnings(as: .error)`, and
  `scripts/fail-on-warnings.sh` fails on a warning the compiler still prints. Guard: `make build`
  and `make test`.
- **No dependency and no bundled asset.** Guard: `scripts/validate.sh` fails on a `.package(` or a
  `resources:` in `Package.swift`.
- **Tests use Swift Testing** (`import Testing`), never XCTest. Guard: review.

A change that would break one of these, or set a new one, stops and asks the owner first.

## Build and validate

| Command | When |
| :--- | :--- |
| `make validate` | On every change: the invariants and the text checks, in seconds, with no compiler. |
| `make check` | Before every commit: build, lint, tests, the demo app's self-check, then `make validate`. |

The Validate workflow runs the same targets. It runs `make validate` for every push. For a push
that changes Swift inputs, it also runs `make build test` on Linux and `make check` on a Mac.

## Versions

Chosen on 2026-12-08, the newest stable of each, read from its official source.

| Tool | Version | Where it is pinned |
| :--- | :--- | :--- |
| Swift tools (the anchor) | 6.4 | `Package.swift` |
| Xcode | 27.2, which carries Swift 6.4.2 | `XCODE_VERSION` in `validate.yml` |
| Swift on Linux | 6.4.2, the `swift:6.4.2-noble` image | the `rules` job in `validate.yml` |
| SwiftLint | 0.65.1 | `SWIFTLINT_VERSION` in `validate.yml` |

The Linux image is one patch behind the newest (6.4.3) so that it equals the Swift of the pinned
Xcode. No file records the Swift version for both a Mac and Linux, so the two pins in
`validate.yml` change together.
