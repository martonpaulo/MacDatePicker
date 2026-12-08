import AppKit

/// The app: its menus and its one window.
final class DemoAppDelegate: NSObject, NSApplicationDelegate, NSMenuItemValidation {
    let windowController = DemoWindowController()
    private(set) var menu = NSMenu()

    /// Builds the menus. The self-check calls it too, and shows nothing.
    func prepare() {
        menu = NSMenu()
        addAppMenu()
        addEditMenu()
        addDebugMenu()
        addWindowMenu()
        NSApp.mainMenu = menu
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        prepare()
        windowController.showWindow(nil)
        NSApp.activate()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    // MARK: Menus

    private func submenu(_ title: String) -> NSMenu {
        let item = NSMenuItem()
        let submenu = NSMenu(title: title)
        item.submenu = submenu
        menu.addItem(item)
        return submenu
    }

    private func addAppMenu() {
        submenu(DemoText.appName).addItem(
            withTitle: DemoText.Menu.quit, action: #selector(NSApplication.terminate), keyEquivalent: "q")
    }

    /// A real Edit menu: its items go down the responder chain, so a field takes them.
    private func addEditMenu() {
        let edit = submenu(DemoText.Menu.edit)
        edit.addItem(withTitle: DemoText.Menu.cut, action: #selector(NSText.cut), keyEquivalent: "x")
        edit.addItem(withTitle: DemoText.Menu.copy, action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: DemoText.Menu.paste, action: #selector(NSText.paste), keyEquivalent: "v")
        edit.addItem(.separator())
        edit.addItem(withTitle: DemoText.Menu.selectAll, action: #selector(NSText.selectAll), keyEquivalent: "a")
    }

    private func addDebugMenu() {
        let debug = submenu(DemoText.Menu.debug)
        for (title, isDark) in [(DemoText.Menu.light, false), (DemoText.Menu.dark, true)] {
            debug.addItem(Self.item(title, #selector(chooseAppearance), isDark))
        }
        debug.addItem(.separator())
        for identifier in DemoSettings.localeIdentifiers {
            debug.addItem(Self.item(DemoSettings.title(of: identifier), #selector(chooseLocale), identifier))
        }
        debug.addItem(.separator())
        for (title, isRightToLeft) in [(DemoText.Menu.leftToRight, false), (DemoText.Menu.rightToLeft, true)] {
            debug.addItem(Self.item(title, #selector(chooseDirection), isRightToLeft))
        }
    }

    private func addWindowMenu() {
        let window = submenu(DemoText.Menu.window)
        window.addItem(
            withTitle: DemoText.Menu.minimize, action: #selector(NSWindow.performMiniaturize), keyEquivalent: "m")
        window.addItem(withTitle: DemoText.Menu.zoom, action: #selector(NSWindow.performZoom), keyEquivalent: "")
        NSApp.windowsMenu = window
    }

    /// An item of the Debug menu that carries the value it chooses.
    private static func item(_ title: String, _ action: Selector, _ value: Any) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.representedObject = value
        return item
    }

    // MARK: Debug menu

    @objc func chooseAppearance(_ sender: NSMenuItem) {
        windowController.settings.isDark = sender.representedObject as? Bool
    }

    @objc func chooseLocale(_ sender: NSMenuItem) {
        guard let identifier = sender.representedObject as? String else { return }
        windowController.settings.localeIdentifier = identifier
    }

    @objc func chooseDirection(_ sender: NSMenuItem) {
        guard let isRightToLeft = sender.representedObject as? Bool else { return }
        windowController.settings.isRightToLeft = isRightToLeft
    }

    private var isDark: Bool {
        windowController.window?.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
    }

    /// Marks the item of each choice that is in effect.
    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        let settings = windowController.settings
        let isChosen: Bool
        switch item.action {
        case #selector(chooseAppearance): isChosen = item.representedObject as? Bool == isDark
        case #selector(chooseLocale): isChosen = item.representedObject as? String == settings.localeIdentifier
        case #selector(chooseDirection): isChosen = item.representedObject as? Bool == settings.isRightToLeft
        default: return true
        }
        item.state = isChosen ? .on : .off
        return true
    }
}
