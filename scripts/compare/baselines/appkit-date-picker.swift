import AppKit

// Baseline: the native date picker, as Tools/Sources/MeasureSampleNative shows it.
func makeSampleView() -> NSView {
    let picker = NSDatePicker(frame: .zero)
    picker.datePickerStyle = .clockAndCalendar
    return picker
}
