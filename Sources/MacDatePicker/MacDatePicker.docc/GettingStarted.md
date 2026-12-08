# Getting started

Add the package, then show a picker in SwiftUI or in AppKit.

## Overview

MacDatePicker needs macOS 27 or later and Swift 6.4.

### Add the package

In Xcode, choose File > Add Package Dependencies and enter the repository URL:

```text
https://github.com/martonpaulo/MacDatePicker
```

In a `Package.swift`, add the package and the `MacDatePicker` product:

```swift
dependencies: [
    .package(
        url: "https://github.com/martonpaulo/MacDatePicker",
        from: "1.0.0"
    ),
],
targets: [
    .target(name: "MyApp", dependencies: ["MacDatePicker"]),
]
```

The first release, `1.0.0`, is not published yet. Until it is, depend on the `main` branch.

### Show a picker in SwiftUI

``MacDatePicker/MacDatePicker`` takes the arguments of `DatePicker`, and
`macDatePickerStyle(_:)` takes the place of `datePickerStyle(_:)`:

```swift
import MacDatePicker
import SwiftUI

struct EventForm: View {
    @State private var start = Date.now

    var body: some View {
        MacDatePicker(
            "Start",
            selection: $start,
            displayedComponents: [.date, .hourAndMinute]
        )
        .macDatePickerStyle(.graphical)
    }
}
```

### Show a picker in AppKit

``MacDatePickerControl`` takes the properties of `NSDatePicker`, with AppKit's own style, mode and
element types:

```swift
import AppKit
import MacDatePicker

func makeStartPicker() -> MacDatePickerControl {
    let picker = MacDatePickerControl(frame: .zero)
    picker.datePickerStyle = .clockAndCalendar
    picker.datePickerElements = [.yearMonthDay, .hourMinute]
    picker.dateValue = .now
    picker.sizeToFit()
    return picker
}
```

The target, the action and the ``MacDatePickerControl/delegate`` work as they do for
`NSDatePicker`.

### Next steps

- <doc:ReplacingTheNativeDatePicker> lists each native member and where it is.
- <doc:TimeZones> explains what the value is and how the time zone changes what is shown.
