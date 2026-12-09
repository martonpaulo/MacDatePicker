# Parity lists

Type: reference

Every public member of the native date controls, read from Apple's documentation, with the
package's status for each. They are the lists of
[#2](https://github.com/martonpaulo/MacDatePicker/issues/2).

Parity is one rule, about macOS only: MacDatePicker offers every member of the native macOS date
picker, with the same name and the same behaviour. It is a superset check. A member the package
adds never fails it, and nothing about iOS is part of it.

| File | Holds | In MacDatePicker |
| :--- | :--- | :--- |
| `macos.json` | `NSDatePicker` with its `Style`, `Mode` and `ElementFlags`, `NSDatePickerCell`, `NSDatePickerCellDelegate`, and SwiftUI's `DatePicker` with every initializer, `DatePickerComponents`, `DatePickerStyle` and each style that macOS has, and the `datePickerStyle(_:)` modifier. | The requirement. `ParitySupersetTests` fails for a member the package lacks, unless the list records it as an exception or as missing, with its reason. |
| `ios.json` | `UIDatePicker` with its `Mode` and `UIDatePickerStyle`, `UICalendarView` with its delegate, decorations and decoration sizes, the selection classes (`UICalendarSelectionSingleDate`, `UICalendarSelectionMultiDate`, `UICalendarSelectionWeekOfYear`) with their delegates, and SwiftUI's `MultiDatePicker`, `WheelDatePickerStyle` and `wheel`. | Documentation only: where each extension comes from. No test fails for an iOS member that is absent. |

## How the lists are made

`scripts/parity_lists.py` reads each type's page from
`https://developer.apple.com/tutorials/data/documentation/<path>.json`, then every member page the
type names, and writes one entry per member. It keeps each page in a folder outside the repository,
so a second run reads nothing from the network:

```sh
python3 -I scripts/parity_lists.py "$(mktemp -d)"
```

The lists were read on 2026-12-08. Only the `status` and the `reason` are written by a person; the
script keeps both when it runs again.

- A member is any symbol whose page lies under the type's own path, so inherited members (from
  `NSControl` or `View`) are left out.
- Overloads share a name and differ in their declaration and URL, such as the 16 initializers of
  `DatePicker`. Apple's overload summary pages (`::OverloadGroup`) repeat one overload, so they
  are left out.
- The SwiftUI types in `macos.json` hold only what Apple marks as available on macOS.

## Entries

| Field | Meaning |
| :--- | :--- |
| `symbol` | The member's name, qualified by its type, such as `NSDatePicker.ElementFlags.timeZone`. |
| `kind` | Apple's kind of symbol: `property`, `method`, `init`, `case`, `class` and so on. |
| `declaration` | The Swift declaration as Apple's page shows it. |
| `url` | The member's documentation page. It is unique in a list. |
| `availability` | Each platform Apple names, with the version that introduced the member (`null` when Apple gives none). |
| `macOS` | Whether macOS has the member itself. |
| `status` | See [Statuses](#statuses). |
| `reason` | Why a member is not offered. Every status but `offered` and `pending` has it. |

## Statuses

| Status | List | Meaning |
| :--- | :--- | :--- |
| `offered` | macOS | The package has the member. `ParitySupersetTests` holds a reference to it that the compiler checks. |
| `exception` | macOS | Deliberately not offered, for the reason given. The reason names the member that takes its place, when one does. |
| `missing` | macOS | Not built yet. It is a gap to close or to decide, not a decision. |
| `pending` | both | Nobody decided. A new macOS member starts here and fails the test until it gets one of the three statuses above. |
| `not adopted` | iOS | An iOS member the owner chose to leave out, with the reason. |

A type takes the `Mac` name of its replacement, and its members keep their names: `NSDatePicker` is
`MacDatePickerControl`, `NSDatePickerCellDelegate` is `MacDatePickerDelegate`, `DatePicker` is
`MacDatePicker` and `DatePickerStyle` is `MacDatePickerStyle`. A style keeps its own word after
`Mac`: `CompactDatePickerStyle` is `MacCompactDatePickerStyle`, and `DatePickerStyleConfiguration`
is `MacDatePickerStyleConfiguration`. The package takes the native
`NSDatePicker.Style`, `Mode` and `ElementFlags` and SwiftUI's `DatePickerComponents` as they are.
A property of `NSDatePickerCell` counts as offered by the property of the same name on the control.

This command prints each macOS member that is not offered, with its status and reason:

```sh
python3 -I scripts/parity_lists.py --report
```

## Tests

- `ParitySupersetTests` in `MacDatePickerTests` compares `macos.json` with the package. It fails
  for an offered member that no longer exists, for a member with no decision, for an exception
  without a reason, and when a new control's values differ from a new `NSDatePicker`'s. It also
  reads the properties of `NSDatePicker` and `NSDatePickerCell` from the Objective-C runtime of
  the SDK it builds with, and fails for one the control lacks and the list does not name as an
  exception or as missing, so a native property that is new since the list was read fails the
  gate ([#63](https://github.com/martonpaulo/MacDatePicker/issues/63)).
- `ParityListTests` in `MacDatePickerKitTests` reads both files and fails on a malformed entry, an
  unknown status, or a member listed twice. It asks for no member.
