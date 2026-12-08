import AppKit

// The baseline sample app: one window with the native date picker.
let application = NSApplication.shared
let picker = NSDatePicker(frame: .zero)
picker.datePickerStyle = .clockAndCalendar
picker.sizeToFit()
let window = NSWindow(contentRect: picker.frame, styleMask: [.titled], backing: .buffered, defer: true)
window.contentView = picker
print(picker.fittingSize)
