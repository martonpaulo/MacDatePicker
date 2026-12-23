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

## Pictures

Swift Package Manager clones the whole repository with its history, so a picture in Git weighs on
every app that adds the package (owner, 2026-12-09,
[#152](https://github.com/martonpaulo/MacDatePicker/issues/152)).

- The only tracked pictures are the README's, in `docs/readme/`: at most 6 files, 300 KB in all,
  and no file over 80 KB. `scripts/picture_check.py`, in `make validate`, refuses anything else,
  except two files of `design/`: the social card (`design/social-card.jpg`, at most 300 KB) and the
  icon (`design/icon.svg`, at most 80 KB) ([#185](https://github.com/martonpaulo/MacDatePicker/issues/185)).
  `scripts/social-card.sh` draws the card from `design/social-card/social-card.html`. The card and
  `product.json` take their blue from the icon, and the icon draws its numbers as outlines of Inter,
  never as text ([#198](https://github.com/martonpaulo/MacDatePicker/issues/198)).
- The README header is written by `readme_header.py` of Workbench from `product.json`; never edit
  the part of `README.md` between its two `header:` lines, or `docs/readme/header/`, by hand. Those
  four SVG files (named in `HEADER` of `scripts/picture_check.py`) are the only pictures allowed there,
  and do not count toward the six of `docs/readme/`
  ([#197](https://github.com/martonpaulo/MacDatePicker/issues/197)).
- `make readme-pictures` writes the README's pictures on a Mac, from the running controls, with no
  window shown: each case in the light appearance, given to the window and never read from the
  Mac, as PNG with a palette of at most 256 colours. Two runs write the same bytes.
- A README picture has the format that weighs least and still shows its text sharp at the width
  the README gives it. Make it as lossless WebP, as PNG with a reduced palette and as plain PNG,
  and keep the smallest that draws wherever the README is shown: the repository's page on
  github.com, and the Swift Package Index, which shows GitHub's rendering of the README. GitHub
  documents PNG, GIF, JPEG and SVG for every context and not WebP in a README, so WebP is kept
  only after it is seen there; else the palette PNG is.
  DocC takes PNG, JPEG, SVG and GIF only, so a picture an article reuses is never WebP.
- In the README, each picture is a plain `img` that names its file by a relative address, which
  the text check follows and the Swift Package Index rewrites. Every reader sees the light
  picture, in any theme: a light picture shows the control best, and a dark twin would double
  the bytes. `scripts/picture_check.py` refuses a `-dark` file (owner, 2026-12-09,
  [#1](https://github.com/martonpaulo/MacDatePicker/issues/1)).
- A capture is evidence, never a tracked file. `make demo-check` and `make captures` write under
  `.scratch/demo/`, which Git ignores, and the Measure workflow attaches the same drawings to its
  run as the `captures` artifact. Cite the run, or attach the picture to the issue it proves.
- No probe, test helper or tool makes macOS show a privacy prompt
  ([#178](https://github.com/martonpaulo/MacDatePicker/issues/178)). A process that captures the
  screen asks for the Screen Recording permission, and a helper with a bundle identifier of its
  own has no grant, so the prompt reaches the Mac's owner with no context. A picture comes from
  one of two paths:
  1. **Offscreen, first choice.** The demo app draws a window that is not shown into a bitmap
     (`DemoBitmap.draw`, in `make demo-check` and `make readme-pictures`). It needs no
     permission. It shows no keyboard focus: a window that is not shown is never the key
     window, and AppKit draws a focus ring only in the key window. A run of 2026-12-14 made the
     month view first responder in such a window, and its drawing had the same bytes with and
     without the focus.
  2. **The real screen, for the keyboard focus or anything else the offscreen drawing cannot
     show.** `screencapture -x -l<window id>` or `screencapture -R`, started from the agent's
     own shell, whose client holds the permission once. The Mac's owner says yes to the use of
     the screen first.

  A helper never calls a screen-capture API from its own process, and never has a bundle
  identifier of its own for that purpose. `scripts/capture_check.py`, in `make validate`,
  refuses a Swift file under `Sources/`, `Tests/` or `Tools/` that names one.
- A probe a lane builds stays under `.scratch/` of its worktree, with its source, until an issue
  records its finding.

## Comparisons with the native control

Every comparison puts the native control first and MacDatePicker second: a table's columns, a
sentence, a row of the demo app, a picture with both (owner, 2026-12-08).

The form of a comparison table, its marks, its units and the width of a page are the rules of
«Readable on the page» in the `bench-project-standards` skill's
`references/public-surface-style.md`. `scripts/text_check.py`, in `make validate`, checks the width
of each table and each code line of `README.md`, and each code line of a DocC article
([#72](https://github.com/martonpaulo/MacDatePicker/issues/72)). What follows is of this repository
alone:

- The numbers come from `make measure` and are written by `make measure-readme`, never by hand.
  `docs/measurements.json` keeps nanoseconds and bytes, and `scripts/measurements.py` writes the
  reader's units from them.
- A factor is the slower value divided by the faster one, taken from the measured values and never
  from the rounded ones. «About the same» is for two values closer than the measured spread, and
  the text under the table says what that spread is.
- The marks are plain triangles with no colour, in the README and everywhere else (owner, 2026-12-15).
- The extensions have one table for each style, with no Style column, so no table is wider than
  the page.
- The size budget, 786,432 bytes in [`docs/product.md`](docs/product.md) and
  `scripts/size_check.sh`, stays in bytes: it is a gate value for maintainers, not reader copy.
- A count that is no score, such as the hit targets and the accessibility elements, has no
  `Result` and no mark. A sentence under its table says what the count means.
- `scripts/test_measurements.py` checks the order of the columns, the marks with and without
  colour, the units and the edge of «about the same».

## Before you open a pull request

Run `make check`. It builds with warnings as errors, lints, runs the tests, draws the demo app,
builds the documentation, checks the repository's invariants, and runs the speed and size checks. The commands are in the [README](README.md#-commands).

Write commit subjects as [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/),
such as `fix: keep the selection when the month changes`.
