# Answered suspicions

Type: reference

Suspected defects that were measured and found not to be defects. Read it before investigating or
reporting one. A suspicion that a row answers is reported again only when its condition is met.

| Date | Suspicion | Measurement | Why it is not a defect | Reopens when | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 2026-12-08 | With `fieldFormat.hourCycle` set, the system's 12-hour or 24-hour setting can still decide the clock of the field in the person's own locale ([#13](https://github.com/martonpaulo/MacDatePicker/issues/13)). | On a Mac whose setting forces 12-hour time, the field of `Locale.current` with `hourCycle` set to 24 hours shows `HH:mm` with no AM/PM segment, and with 12 hours it shows `h:mm a`. A plain `DateFormatter` with `Locale.current` on the same Mac writes `h:mm a` for the template `Hmm`. | `DateFormatter.picker` builds its locale again from `Locale.Components`. The setting then is the locale's `hours` keyword, which a template with an explicit `h` or `H` overrides, and which the native layout (`j`) still follows. `theHourCycleWinsOverTheSystemSetting` fails when the formatter takes the person's locale as it is. | A field with `hourCycle` set shows the other clock on a Mac whose setting forces 24-hour time, which was not measured on a real setting, only with the `hours=h23` keyword. | answered |
