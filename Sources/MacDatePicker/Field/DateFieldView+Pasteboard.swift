import AppKit
import MacDatePickerKit

/// Copy, Paste and Cut in the field, as the standard responder actions, so the app's Edit menu,
/// the keys and the field's own context menu all reach them. The native field has none.
extension DateFieldView: NSUserInterfaceValidations {
    private var canCopy: Bool { allowsPasteboard && !source.isEmpty }
    private var canPaste: Bool { allowsPasteboard && isEnabled }
    /// Cut leaves no date, so it needs a date that can be absent.
    private var canCut: Bool { canCopy && isEnabled && source.canBeEmpty }

    /// Writes the date as the text the field shows. No pasteboard type for a date exists.
    @objc func copy(_ sender: Any?) {
        guard canCopy else { return }
        pasteboard.clearContents()
        pasteboard.setString(source.text, forType: .string)
    }

    /// Reads a date from the pasteboard's text and tells the owner, which moves it inside its
    /// limits, asks its delegate and sends its action for a real change. A text that is no date
    /// changes nothing.
    @objc func paste(_ sender: Any?) {
        guard canPaste else { return }
        guard let text = pasteboard.string(forType: .string), let value = source.value(pasting: text) else {
            return refuse()
        }
        endTyping()
        tell(value)
    }

    @objc func cut(_ sender: Any?) {
        guard canCut else { return }
        copy(sender)
        clear()
    }

    func validateUserInterfaceItem(_ item: any NSValidatedUserInterfaceItem) -> Bool {
        switch item.action {
        case #selector(copy(_:)): canCopy
        case #selector(paste(_:)): canPaste && pasteboard.availableType(from: [.string]) != nil
        case #selector(cut(_:)): canCut
        default: true
        }
    }

    /// The context menu: the system's own Cut, Copy and Paste items of a text view, so their
    /// titles are in the person's language. Cut is left out when the date cannot be absent.
    override func menu(for event: NSEvent) -> NSMenu? {
        guard allowsPasteboard else { return super.menu(for: event) }
        let menu = NSMenu()
        for item in NSTextView.defaultMenu?.items ?? [] {
            guard let action = item.action, Self.pasteboardKeys.values.contains(action) else { continue }
            if action == #selector(cut(_:)), !source.canBeEmpty { continue }
            let own = NSMenuItem(title: item.title, action: action, keyEquivalent: "")
            own.target = self
            menu.addItem(own)
        }
        return menu.items.isEmpty ? super.menu(for: event) : menu
    }

    /// The keys of the three actions, for an app that has no Edit menu to give them.
    private static let pasteboardKeys = [
        "x": #selector(cut(_:)), "c": #selector(copy(_:)), "v": #selector(paste(_:)),
    ]

    /// Caps Lock changes neither the shortcut nor its key, as in the Edit menu (#62).
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard allowsPasteboard, isFocused,
            event.modifierFlags.intersection(.deviceIndependentFlagsMask).subtracting(.capsLock) == .command,
            let action = event.charactersIgnoringModifiers.flatMap({ Self.pasteboardKeys[$0.lowercased()] })
        else { return super.performKeyEquivalent(with: event) }
        switch action {
        case #selector(copy(_:)): copy(nil)
        case #selector(paste(_:)): paste(nil)
        default:
            guard canCut else { return super.performKeyEquivalent(with: event) }
            cut(nil)
        }
        return true
    }
}
