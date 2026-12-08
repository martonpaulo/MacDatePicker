# Cocoa bindings and key-value observing

Bind the control to a model, as `NSDatePicker` binds.

## Overview

``MacDatePickerControl`` exposes every binding of `NSDatePicker`: `value`, `minValue`, `maxValue`,
`textColor`, and those of every control, such as `enabled`. A model's date reaches the control when
it changes, and a change the person makes reaches the model once, with the action.

```swift
final class Event: NSObject {
    @objc dynamic var start = Date(timeIntervalSinceReferenceDate: 0)
}

func bindStart(of picker: MacDatePickerControl, to event: Event) {
    picker.bind(
        .value,
        to: event,
        withKeyPath: #keyPath(Event.start),
        options: nil
    )
}
```

A value that is no date changes nothing, as natively, so a model without a date needs the binding's
null placeholder. In the ``MacDatePickerSelectionKind/optionalDate`` kind, the `value` binding is
``MacDatePickerControl/selectedDate``, and no value clears the date.

### Key-value observing

``MacDatePickerControl/dateValue``, ``MacDatePickerControl/timeInterval``,
``MacDatePickerControl/minDate`` and ``MacDatePickerControl/maxDate`` are key-value observing
compliant, as natively. So are ``MacDatePickerControl/duration`` and the key `selectedElement`,
whose value is the raw value of ``MacDatePickerControl/selectedElement`` as a number. An observer is told once for each change, by code or by the person.
