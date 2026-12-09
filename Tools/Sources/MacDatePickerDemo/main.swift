import AppKit

// The demo app of the screen check: every style and capability of MacDatePicker beside the
// native control. `--self-check` draws each section to a picture and shows no window, and
// `--readme-pictures FOLDER` writes the pictures of the README there.
let application = NSApplication.shared
let delegate = DemoAppDelegate()

if CommandLine.arguments.contains(DemoSelfCheck.flag) {
    application.setActivationPolicy(.prohibited)
    exit(DemoSelfCheck.run(delegate))
}

if let index = CommandLine.arguments.firstIndex(of: DemoReadmePictures.flag), CommandLine.arguments.count > index + 1 {
    application.setActivationPolicy(.prohibited)
    exit(DemoReadmePictures.run(folder: CommandLine.arguments[index + 1]))
}

application.delegate = delegate
application.setActivationPolicy(.regular)
application.run()
