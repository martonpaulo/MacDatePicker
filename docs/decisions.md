# Decisions

The history of this project's consequential decisions. `AGENTS.md` and the other documents state
only the current rule; when it was decided, what it replaced and where the rule lives are here.

## Decision index

| Date | Issue | What changed | What it replaced | Rule now in |
| --- | --- | --- | --- | --- |
| 2026-12-08 | Owner, [#29](https://github.com/martonpaulo/MacDatePicker/issues/29) | `Package.swift` declares the control's product and targets on a Mac and also when the Swift Package Index reads the manifest (`SPI_PROCESSING` set), so the index's page lists the library product | The control's targets existed only on a Mac, and the index, which reads the manifest on Linux, saw no product | `docs/architecture.md` › Patterns |
| 2026-12-08 | Owner, [#15](https://github.com/martonpaulo/MacDatePicker/issues/15) | A cloud session never pushes `main`: it pushes its own branch and opens a pull request, the `Validate` workflow checks it on GitHub's Linux and macOS runners, the agent merges it by a merge commit on green CI and leaves it open on red until a fix is pushed. The Mac takes no part | No rule for a cloud session: every change went straight to `main` from the Mac | `AGENTS.md` › Project identity and policy (Branch, Push and Merge policy) |
| 2026-12-08 | Owner, [#7](https://github.com/martonpaulo/MacDatePicker/issues/7) | The field of the text styles reads the rule it shows through one interface, `FieldSource`, so a date and a duration share one view | `DateFieldView` written against `DateFieldSegments` and `DateFieldEditing` alone | `docs/architecture.md` › Patterns |
