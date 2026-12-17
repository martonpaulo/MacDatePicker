import AppKit
import Testing

@testable import MacDatePicker

/// Copy, Paste and Cut in the text styles, on a pasteboard of the test's own. The instant is
/// 17 December 2026, 15:30:20 UTC.
@Suite struct CopyPasteTests {
    private typealias Harness = FieldHarness

    /// A field with a pasteboard no other process reads, and a count of the refused pastes.
    private final class Desk {
        let harness: Harness
        let pasteboard = NSPasteboard.withUniqueName()
        var refusals = 0

        var field: DateFieldView { harness.field }
        var control: MacDatePickerControl { harness.control }

        init(_ elements: NSDatePicker.ElementFlags = .yearMonthDay) {
            harness = Harness(elements)
            harness.field.pasteboard = pasteboard
            harness.field.refuse = { [unowned self] in refusals += 1 }
            harness.reset()
        }

        isolated deinit { pasteboard.releaseGlobally() }

        func paste(_ text: String) {
            pasteboard.clearContents()
            pasteboard.setString(text, forType: .string)
            field.paste(nil)
        }

        var copied: String? { pasteboard.string(forType: .string) }
    }

    private static func item(_ action: Selector) -> NSMenuItem {
        NSMenuItem(title: "", action: action, keyEquivalent: "")
    }

    private static let copy = #selector(DateFieldView.copy(_:))
    private static let paste = #selector(DateFieldView.paste(_:))
    private static let cut = #selector(DateFieldView.cut(_:))

    // MARK: Copy

    @Test func copyWritesTheDateAsTheFieldShowsIt() {
        let desk = Desk([.yearMonthDay, .hourMinute])

        desk.field.copy(nil)

        #expect(desk.copied == desk.harness.text)
        #expect(desk.copied == "12/17/2026, 3:30\u{202F}PM")
        // Text alone, under its current name and the name older apps read.
        #expect(desk.pasteboard.types?.first == .string && desk.pasteboard.data(forType: .tiff) == nil)
        #expect(desk.harness.receiver.actions == 0)
    }

    // MARK: Paste

    @Test func pasteReadsTheFieldsFormatAndISO8601AndSendsTheActionForARealChange() {
        let desk = Desk()

        desk.paste("3/9/2030")
        #expect(desk.control.dateValue == Harness.date(2030, 3, 9))
        #expect(desk.harness.text == "03/09/2030")
        #expect(desk.harness.receiver.actions == 1)

        desk.paste("2031-01-02")
        #expect(desk.control.dateValue == Harness.date(2031, 1, 2))
        #expect(desk.harness.receiver.actions == 2)

        // The same date again changes nothing: the delegate is asked and no action is sent.
        let asked = desk.harness.receiver.proposals.count
        desk.paste("1/2/2031")
        #expect(desk.harness.receiver.proposals.count == asked + 1)
        #expect(desk.harness.receiver.actions == 2)
        #expect(desk.refusals == 0)
    }

    @Test func aPastedDateIsMovedInsideTheLimitsAndTheDelegateDecides() {
        let desk = Desk()
        desk.control.maxDate = Harness.date(2027, 1, 31)

        desk.paste("2030-03-09")
        #expect(desk.control.dateValue == Harness.date(2027, 1, 31))

        desk.harness.receiver.replacement = Harness.date(2026, 6, 6)
        desk.paste("12/25/2026")
        #expect(desk.control.dateValue == Harness.date(2026, 6, 6))
        #expect(desk.harness.receiver.actions == 2)
    }

    @Test(arguments: ["tomorrow", "", "12/8", "2030-13-45"])
    func aTextThatIsNoDateChangesNothingAndIsRefused(text: String) {
        let desk = Desk()

        desk.paste(text)

        #expect(desk.refusals == 1)
        #expect(desk.control.dateValue == Harness.date(2026, 12, 17))
        #expect(desk.harness.receiver.actions == 0 && desk.harness.receiver.proposals.isEmpty)
    }

    @Test func aPasteboardWithNoTextIsRefused() {
        let desk = Desk()
        desk.pasteboard.clearContents()

        desk.field.paste(nil)

        #expect(desk.refusals == 1)
        #expect(!desk.field.validateUserInterfaceItem(Self.item(Self.paste)))
    }

    @Test func aPasteEndsTheTypingAndFillsAFieldWithNoDate() {
        let desk = Desk()
        desk.control.now = { Harness.date(2027, 3, 3, 9, 15, 0) }
        desk.control.selectionKind = .optionalDate
        desk.control.selectedDate = nil
        desk.harness.type("1", into: .day)

        desk.paste("2030-03-09")

        #expect(desk.control.selectedDate == Harness.date(2030, 3, 9, 9, 15, 0))
        #expect(desk.field.entry == nil)
        #expect(desk.harness.receiver.actions == 1)
    }

    // MARK: Cut

    @Test func cutNeedsADateThatCanBeAbsent() {
        let desk = Desk()

        desk.field.cut(nil)
        #expect(desk.copied == nil)
        #expect(!desk.field.validateUserInterfaceItem(Self.item(Self.cut)))

        desk.control.selectionKind = .optionalDate
        #expect(desk.field.validateUserInterfaceItem(Self.item(Self.cut)))
        desk.field.cut(nil)
        #expect(desk.copied == "12/17/2026")
        #expect(desk.control.selectedDate == nil)
        #expect(desk.harness.receiver.actions == 1)

        // With no date nothing is left to copy or to cut, and a paste brings the date back.
        #expect(!desk.field.validateUserInterfaceItem(Self.item(Self.copy)))
        #expect(!desk.field.validateUserInterfaceItem(Self.item(Self.cut)))
        desk.field.paste(nil)
        #expect(desk.harness.text == "12/17/2026")
    }

    // MARK: The menus and the keys

    @Test func theEditMenuIsValidatedAndTheSwitchTurnsEverythingOff() throws {
        let desk = Desk()
        desk.pasteboard.setString("2030-03-09", forType: .string)

        #expect(desk.control.allowsCopyAndPaste)
        #expect(desk.field.validateUserInterfaceItem(Self.item(Self.copy)))
        #expect(desk.field.validateUserInterfaceItem(Self.item(Self.paste)))
        #expect(desk.field.responds(to: Self.copy) && desk.field.responds(to: Self.paste))

        desk.control.isEnabled = false
        #expect(desk.field.validateUserInterfaceItem(Self.item(Self.copy)))
        #expect(!desk.field.validateUserInterfaceItem(Self.item(Self.paste)))
        desk.control.isEnabled = true

        desk.control.allowsCopyAndPaste = false
        #expect(!desk.field.validateUserInterfaceItem(Self.item(Self.copy)))
        #expect(!desk.field.validateUserInterfaceItem(Self.item(Self.paste)))
        desk.field.paste(nil)
        desk.field.copy(nil)
        #expect(desk.copied == "2030-03-09")
        #expect(desk.control.dateValue == Harness.date(2026, 12, 17))
        #expect(desk.field.menu(for: try Self.event(.rightMouseDown)) == nil)
        #expect(desk.refusals == 0)
    }

    private static func event(_ type: NSEvent.EventType) throws -> NSEvent {
        try #require(
            NSEvent.mouseEvent(
                with: type, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil,
                eventNumber: 0, clickCount: 1, pressure: 1))
    }

    @Test func theContextMenuHasTheSystemsOwnItems() throws {
        let desk = Desk()
        let system = NSTextView.defaultMenu?.items ?? []
        func title(_ action: Selector) -> String? { system.first { $0.action == action }?.title }

        let menu = try #require(desk.field.menu(for: try Self.event(.rightMouseDown)))
        #expect(menu.items.map(\.action) == [Self.copy, Self.paste])
        #expect(menu.items.map(\.title) == [title(Self.copy), title(Self.paste)])
        #expect(menu.items.allSatisfy { !$0.title.isEmpty && $0.target === desk.field })

        desk.control.selectionKind = .optionalDate
        let withCut = try #require(desk.field.menu(for: try Self.event(.rightMouseDown)))
        #expect(withCut.items.map(\.action) == [Self.cut, Self.copy, Self.paste])
    }

    @Test func commandWithCAndVReachTheFieldThatHasTheFocus() throws {
        let desk = Desk()
        let window = Offscreen.window(holding: desk.control)
        func press(_ key: String, _ flags: NSEvent.ModifierFlags = .command) throws -> Bool {
            let event = try #require(
                NSEvent.keyEvent(
                    with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0,
                    windowNumber: window.windowNumber, context: nil, characters: key,
                    charactersIgnoringModifiers: key, isARepeat: false, keyCode: 0))
            return desk.field.performKeyEquivalent(with: event)
        }

        // Without the focus the keys are another view's.
        #expect(try !press("c"))
        window.makeFirstResponder(desk.field)
        #expect(try press("c"))
        #expect(desk.copied == "12/17/2026")

        desk.pasteboard.clearContents()
        desk.pasteboard.setString("2030-03-09", forType: .string)
        #expect(try press("v"))
        #expect(desk.control.dateValue == Harness.date(2030, 3, 9))
        // Cut is not offered here, and other keys are not the field's.
        #expect(try !press("x"))
        #expect(try !press("c", [.command, .shift]))
        #expect(try !press("a"))
    }

    /// Caps Lock on: the keys arrive in upper case with the Caps Lock flag, and still copy, paste
    /// and cut, as the Edit menu's shortcuts do (#62).
    @Test func commandWithCVAndXWorkWithCapsLockOn() throws {
        let desk = Desk()
        let window = Offscreen.window(holding: desk.control)
        window.makeFirstResponder(desk.field)
        func press(_ key: String) throws -> Bool {
            let event = try #require(
                NSEvent.keyEvent(
                    with: .keyDown, location: .zero, modifierFlags: [.command, .capsLock], timestamp: 0,
                    windowNumber: window.windowNumber, context: nil, characters: key,
                    charactersIgnoringModifiers: key, isARepeat: false, keyCode: 0))
            return desk.field.performKeyEquivalent(with: event)
        }

        #expect(try press("C"))
        #expect(desk.copied == "12/17/2026")
        desk.pasteboard.clearContents()
        desk.pasteboard.setString("2030-03-09", forType: .string)
        #expect(try press("V"))
        #expect(desk.control.dateValue == Harness.date(2030, 3, 9))

        desk.control.selectionKind = .optionalDate
        #expect(try press("X"))
        #expect(desk.control.selectedDate == nil && desk.copied == "03/09/2030")
    }

    @Test func theModifierTurnsItOffInSwiftUI() {
        var extensions = MacDatePickerExtensions()
        #expect(extensions.allowsCopyAndPaste)
        extensions.allowsCopyAndPaste = false
        let control = MacDatePickerControl(frame: .zero)

        extensions.apply(to: control)

        #expect(!control.allowsCopyAndPaste && !control.field.allowsPasteboard)
    }
}
