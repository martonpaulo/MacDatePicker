import AppKit
import MacDatePicker

/// Builds the window without showing it, draws each section to a picture in both appearances,
/// then changes the locale and the layout direction through the Debug menu's own actions.
enum DemoSelfCheck {
    static let flag = "--self-check"
    private static let folder = ".scratch/demo"
    private static let scale = 2

    private struct Failure: Error {
        let reason: String
    }

    static func run(_ delegate: DemoAppDelegate) -> Int32 {
        do {
            let count = try check(delegate)
            say("\(DemoText.SelfCheck.passed) \(count) \(DemoText.SelfCheck.pictures)")
            return EXIT_SUCCESS
        } catch {
            say("\(DemoText.SelfCheck.failed) \(error)")
            return EXIT_FAILURE
        }
    }

    private static func say(_ line: String) {
        FileHandle.standardOutput.write(Data("\(line)\n".utf8))
    }

    private static func check(_ delegate: DemoAppDelegate) throws -> Int {
        delegate.prepare()
        let controller = delegate.windowController
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        var count = 0
        let debug = try items(of: DemoText.Menu.debug, in: delegate.menu)
        let edit = try items(of: DemoText.Menu.edit, in: delegate.menu)
        for action in [#selector(NSText.cut), #selector(NSText.copy(_:)), #selector(NSText.paste)]
        where !edit.contains(where: { $0.action == action }) {
            throw Failure(reason: "\(DemoText.Menu.edit): \(action)")
        }

        // Every section, as each appearance item of the Debug menu leaves it.
        for look in debug where look.action == #selector(DemoAppDelegate.chooseAppearance) {
            delegate.chooseAppearance(look)
            for index in DemoSection.all.indices {
                controller.sectionIndex = index
                try write(controller, named: "\(DemoSection.all[index].slug)-\(look.title)")
                count += 1
            }
        }
        // The first section in each locale, then in each layout direction, with no relaunch.
        controller.sectionIndex = 0
        for locale in debug where locale.action == #selector(DemoAppDelegate.chooseLocale) {
            delegate.chooseLocale(locale)
            try write(controller, named: "locale-\(controller.settings.localeIdentifier)")
            count += 1
        }
        if let first = debug.first(where: { $0.action == #selector(DemoAppDelegate.chooseLocale) }) {
            delegate.chooseLocale(first)
        }
        for direction in debug.reversed() where direction.action == #selector(DemoAppDelegate.chooseDirection) {
            delegate.chooseDirection(direction)
            try write(controller, named: "direction-\(direction.title)")
            count += 1
        }
        return count
    }

    private static func items(of title: String, in menu: NSMenu) throws -> [NSMenuItem] {
        guard let items = menu.items.compactMap(\.submenu).first(where: { $0.title == title })?.items else {
            throw Failure(reason: title)
        }
        return items
    }

    /// Draws the rows of the selected section, whole, on the window's background.
    private static func write(_ controller: DemoWindowController, named name: String) throws {
        let view = controller.rows
        guard let window = controller.window else { throw Failure(reason: name) }
        window.setContentSize(view.fittingSize)
        window.layoutIfNeeded()
        let size = view.bounds.size
        // Every picker has a size and lies inside the picture.
        let frames = pickers(in: view).map { $0.convert($0.bounds, to: view) }
        guard !frames.isEmpty, frames.allSatisfy({ !$0.isEmpty && view.bounds.contains($0) }) else {
            throw Failure(reason: name)
        }
        let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(size.width) * scale, pixelsHigh: Int(size.height) * scale,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
            bytesPerRow: 0, bitsPerPixel: 0)
        // The size in points comes first, so the context draws at the scale of the bitmap.
        bitmap?.size = size
        guard let page = bitmap, let context = NSGraphicsContext(bitmapImageRep: page) else {
            throw Failure(reason: name)
        }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        window.effectiveAppearance.performAsCurrentDrawingAppearance {
            NSColor.windowBackgroundColor.setFill()
            CGRect(origin: .zero, size: size).fill()
        }
        view.displayIgnoringOpacity(view.bounds, in: context)
        NSGraphicsContext.restoreGraphicsState()
        let file = "\(folder)/\(name.lowercased().replacing(" ", with: "-")).png"
        guard let data = page.representation(using: .png, properties: [:]) else { throw Failure(reason: file) }
        try data.write(to: URL(fileURLWithPath: file))
        say("\(DemoText.SelfCheck.wrote) \(file)")
    }

    /// The pickers a view holds, native and MacDatePicker's.
    private static func pickers(in view: NSView) -> [NSView] {
        view is NSDatePicker || view is MacDatePickerControl ? [view] : view.subviews.flatMap(pickers)
    }
}
