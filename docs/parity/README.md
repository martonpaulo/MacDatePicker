# Parity lists

Type: reference

Every public member of the native date controls, read from Apple's documentation, with the
package's status for each. They are the lists of
[#2](https://github.com/martonpaulo/MacDatePicker/issues/2) and of the limit «Extensions beyond
native macOS» in [`product.md`](../product.md#limits-the-owner-set).

| File | Holds | In MacDatePicker |
| :--- | :--- | :--- |
| `macos.json` | `NSDatePicker` with its `Style`, `Mode` and `ElementFlags`, `NSDatePickerCell`, `NSDatePickerCellDelegate`, and SwiftUI's `DatePicker` with every initializer, `DatePickerComponents`, `DatePickerStyle` and each style that macOS has, and the `datePickerStyle(_:)` modifier. | The default. A plain replacement of the native control uses only these members and behaves as the native control. |
| `ios.json` | `UIDatePicker` with its `Mode` and `UIDatePickerStyle`, `UICalendarView` with its delegate, decorations and decoration sizes, the selection classes (`UICalendarSelectionSingleDate`, `UICalendarSelectionMultiDate`, `UICalendarSelectionWeekOfYear`) with their delegates, and SwiftUI's `MultiDatePicker`, `WheelDatePickerStyle` and `wheel`. | Opt-in extensions. Each is an added parameter with a default that changes nothing, in a Mac form, as `product.md` defines. |

## How the lists are made

`scripts/parity_lists.py` reads each type's page from
`https://developer.apple.com/tutorials/data/documentation/<path>.json`, then every member page the
type names, and writes one entry per member. It keeps each page in a folder outside the repository,
so a second run reads nothing from the network:

```sh
python3 -I scripts/parity_lists.py "$(mktemp -d)"
```

The lists were read on 2026-12-08. Nothing in them is typed by hand.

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
| `status` | `pending`: not checked as implemented yet. `not adopted`: left out on purpose. |
| `reason` | Why a member is `not adopted`. Only such a member has it. |

A rerun keeps the status and the reason of each member already in a list. `ParityListTests` in
`MacDatePickerKitTests` reads both files and fails on a malformed entry, an unknown status, or a
member listed twice. Comparing the lists with the package's public API is the rest of
[#2](https://github.com/martonpaulo/MacDatePicker/issues/2) and needs a Mac.
