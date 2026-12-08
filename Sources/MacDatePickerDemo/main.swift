import AppKit

// The demo app of the screen check: every style and capability of MacDatePicker beside the
// native control. `--self-check` draws each section to a picture and shows no window.
let application = NSApplication.shared
let delegate = DemoAppDelegate()

if CommandLine.arguments.contains(DemoSelfCheck.flag) {
    application.setActivationPolicy(.prohibited)
    exit(DemoSelfCheck.run(delegate))
}

application.delegate = delegate
application.setActivationPolicy(.regular)
application.run()
