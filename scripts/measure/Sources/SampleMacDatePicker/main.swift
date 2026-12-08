import AppKit
import MacDatePicker

// The same sample app with MacDatePicker in place of the native date picker.
let application = NSApplication.shared
let picker = MacDatePickerControl(frame: .zero)
picker.datePickerStyle = .clockAndCalendar
picker.frame.size = picker.fittingSize
let window = NSWindow(contentRect: picker.frame, styleMask: [.titled], backing: .buffered, defer: true)
window.contentView = picker
print(picker.fittingSize)
