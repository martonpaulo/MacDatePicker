import AppKit
import MacDatePickerKit

/// A key the field handles. Every other key goes to the next responder, as natively.
enum DateFieldKey: Equatable {
    case left
    case right
    case up
    case down
    case tab
    case backTab
    case delete
    case forwardDelete
    case confirm
    case character(Character)

    /// The character of the Escape key.
    static let escape: Character = "\u{1B}"

    /// The key of an event. An arrow means the same with Shift, Option or Command; a character
    /// typed with Command is not the field's.
    init?(_ event: NSEvent) {
        switch event.specialKey {
        case .leftArrow?: self = .left
        case .rightArrow?: self = .right
        case .upArrow?: self = .up
        case .downArrow?: self = .down
        case .tab?: self = event.modifierFlags.contains(.shift) ? .backTab : .tab
        case .backTab?: self = .backTab
        case .delete?, .backspace?: self = .delete
        case .deleteForward?: self = .forwardDelete
        case .carriageReturn?, .enter?: self = .confirm
        default:
            guard !event.modifierFlags.contains(.command), let characters = event.characters,
                let character = characters.first, characters.count == 1
            else { return nil }
            self = .character(character)
        }
    }
}

extension DateFieldView {
    // MARK: Pointer

    override func mouseDown(with event: NSEvent) {
        guard isEnabled else { return }
        window?.makeFirstResponder(self)
        press(at: convert(event.locationInWindow, from: nil))
    }

    /// A press selects the segment under it.
    func press(at point: CGPoint) {
        guard isEnabled, let part = part(at: point) else { return }
        commitEntry()
        if part == selectedPart { onSelectionChange?() } else { select(part) }
    }

    // MARK: Keyboard

    override func keyDown(with event: NSEvent) {
        guard isEnabled, let key = DateFieldKey(event), handle(key) else { return super.keyDown(with: event) }
    }

    /// Does what a key does in the native field. `false` means the key is not the field's and goes
    /// to the next responder: Tab at the last segment, Return with nothing typed, an unknown letter.
    func handle(_ key: DateFieldKey) -> Bool {
        guard let selected = selectedPart else { return false }
        switch key {
        case .left:
            commitEntry()
            select(source.part(from: selected, .left, drawn: drawnParts))
        case .right:
            commitEntry()
            select(source.part(from: selected, .right, drawn: drawnParts))
        case .tab, .backTab:
            commitEntry()
            let next = key == .tab ? source.part(after: selected) : source.part(before: selected)
            guard let next else { return false }
            select(next)
        case .up: step(.up)
        case .down: step(.down)
        case .confirm:
            guard entry != nil else { return false }
            commitEntry()
        case .delete: deleteLastDigit()
        // Natively the key does nothing. It clears a date that can be absent.
        case .forwardDelete: clear()
        case .character(let character): return type(character)
        }
        return true
    }

    /// One step of the selected segment, for the arrow keys, the stepper and assistive
    /// technology alike. Digits that wait become final first.
    func step(_ step: DateFieldStep) {
        commitEntry()
        guard isEnabled, let selected = selectedPart else { return }
        // The first step of a field with no date gives the date it starts from.
        tell(source.isEmpty ? source.start : source.stepped(selected, step))
    }

    private func type(_ character: Character) -> Bool {
        guard let selected = selectedPart else { return false }
        // Escape is the field's only while its owner has something to close with it.
        if character == DateFieldKey.escape { return onCancel?() ?? false }
        if DateFieldEditing.movesToNextSegment(character) {
            commitEntry()
            select(source.part(after: selected))
            return true
        }
        if source.value(typingLetter: character) != nil {
            commitEntry()
            if let value = source.value(typingLetter: character) { tell(value) }
            return true
        }
        guard character.isWholeNumber else { return false }
        // A segment that takes no digit, or none yet, still consumes the key.
        guard !isTypingLocked,
            let typed = source.typing(character, into: selected, after: entry)
        else { return true }
        if let waiting = typed.entry {
            entry = waiting
        } else {
            entry = nil
            tell(typed.value)
            isTypingLocked = true
        }
        restartDelay()
        return true
    }

    /// Delete removes the last digit of the selected segment, as natively. When the date can be
    /// absent, Delete in a segment with no digit left, or in one that is not written in digits,
    /// clears the whole date.
    private func deleteLastDigit() {
        guard !isTypingLocked, let selected = selectedPart else { return }
        // A field with no date has only the digits being typed.
        if source.isEmpty, entry == nil { return }
        if source.canBeEmpty, entry?.count == 0 { return clear() }
        guard let shorter = source.deleting(in: selected, after: entry) else { return clear() }
        entry = shorter
        restartDelay()
    }

    /// Leaves the field with no date, when the date can be absent. The owner sets the model.
    func clear() {
        guard isEnabled, source.canBeEmpty, !source.isEmpty else { return }
        endTyping()
        onClear?()
    }

    // MARK: Typing state

    /// Makes the digits that wait final. The owner is told even when they change nothing, so its
    /// delegate is asked, as natively.
    func commitEntry() {
        guard let waiting = entry else { return }
        endTyping()
        // Digits that are no value leave a field with no date as it is.
        if source.isEmpty, !source.isValue(waiting) { return }
        tell(source.committing(waiting))
    }

    /// Tells the owner the value a key, a typed value, a step or a pasted text gives, and
    /// assistive technology when the owner takes it (#59).
    func tell(_ value: FieldValue) {
        let shown = (model: model, duration: duration)
        switch value {
        case .date(let date): onChange?(date)
        case .duration(let seconds): onDurationChange?(seconds)
        }
        if model != shown.model || duration != shown.duration { post(.valueChanged) }
    }

    /// Forgets the typing state without a change.
    func endTyping() {
        cancelDelay?()
        cancelDelay = nil
        isTypingLocked = false
        if entry != nil { entry = nil }
    }

    private func restartDelay() {
        cancelDelay?()
        cancelDelay = scheduler.schedule(FieldMetrics.pendingDigitDelay, nil) { [weak self] in
            self?.delayEnded()
        }
    }

    private func delayEnded() {
        cancelDelay = nil
        isTypingLocked = false
        commitEntry()
    }
}
