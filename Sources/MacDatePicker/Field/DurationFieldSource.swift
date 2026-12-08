import Foundation
import MacDatePickerKit

/// A length of time as the field reads it: the hours, minutes and seconds of `DurationField` as
/// the hour, minute and second segments. It is never empty and has no half of the day.
struct DurationFieldSource: FieldSource {
    let rule: DurationField
    let segments: [DateFieldSegments.Segment]

    init(_ rule: DurationField) {
        self.rule = rule
        segments = rule.fieldSegments
    }

    var isRightToLeft: Bool { rule.isRightToLeft }
    var text: String { rule.text }
    var isEmpty: Bool { false }
    var canBeEmpty: Bool { false }
    var start: FieldValue { .duration(rule.duration) }
    var accessibilityValue: Any? { rule.duration }

    func possibleTexts(of part: DateFieldPart) -> Set<String> {
        DurationField.Part(part).map(rule.possibleTexts(of:)) ?? []
    }

    func placeholder(of part: DateFieldPart) -> String { "" }

    func label(of part: DateFieldPart) -> String? {
        var calendar = Calendar.current
        calendar.locale = rule.locale
        switch DurationField.Part(part) {
        case .hours?: return name(of: .hour, one: DateComponents(hour: 1), calendar: calendar)
        case .minutes?: return name(of: .minute, one: DateComponents(minute: 1), calendar: calendar)
        case .seconds?: return name(of: .second, one: DateComponents(second: 1), calendar: calendar)
        case nil: return nil
        }
    }

    /// An arrow follows the screen and wraps to the other end, as in the date field.
    func part(from part: DateFieldPart, _ arrow: DateFieldEditing.Arrow, drawn: [DateFieldPart]) -> DateFieldPart? {
        guard let index = drawn.firstIndex(of: part) else { return drawn.first }
        return drawn[(index + (arrow == .right ? 1 : drawn.count - 1)) % drawn.count]
    }

    func part(after part: DateFieldPart) -> DateFieldPart? { neighbour(of: part, 1) }
    func part(before part: DateFieldPart) -> DateFieldPart? { neighbour(of: part, -1) }

    private func neighbour(of part: DateFieldPart, _ offset: Int) -> DateFieldPart? {
        let parts = parts
        guard let index = parts.firstIndex(of: part), parts.indices.contains(index + offset) else { return nil }
        return parts[index + offset]
    }

    func stepped(_ part: DateFieldPart, _ step: DateFieldStep) -> FieldValue {
        .duration(DurationField.Part(part).map { rule.stepped($0, step).duration } ?? rule.duration)
    }

    func typing(_ character: Character, into part: DateFieldPart, after entry: FieldEntry?) -> FieldTyped? {
        guard let part = DurationField.Part(part), let typed = rule.typing(character, into: part, after: own(entry))
        else { return nil }
        return FieldTyped(value: .duration(typed.field.duration), entry: typed.entry.map(FieldEntry.duration))
    }

    func value(typingLetter character: Character) -> FieldValue? { nil }

    func isValue(_ entry: FieldEntry) -> Bool { entry.count > 0 }

    func committing(_ entry: FieldEntry) -> FieldValue {
        .duration(own(entry).map { rule.committing($0).duration } ?? rule.duration)
    }

    func deleting(in part: DateFieldPart, after entry: FieldEntry?) -> FieldEntry? {
        DurationField.Part(part).map { .duration(rule.deleting(in: $0, after: own(entry))) }
    }

    func text(of entry: FieldEntry) -> String { own(entry).map(rule.text(of:)) ?? "" }

    func value(pasting text: String) -> FieldValue? { rule.pasting(text).map { .duration($0.duration) } }

    /// The digits as the duration rule holds them.
    private func own(_ entry: FieldEntry?) -> DurationField.Entry? {
        guard case .duration(let own)? = entry else { return nil }
        return own
    }
}
