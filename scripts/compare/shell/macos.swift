import AppKit

// The sample app of scripts/compare_size.sh on macOS: one window that shows the view of the
// sample file beside it. It is built and measured, never run.
let application = NSApplication.shared
let view = makeSampleView()
view.frame.size = view.fittingSize
let window = NSWindow(contentRect: view.frame, styleMask: [.titled], backing: .buffered, defer: true)
window.contentView = view
