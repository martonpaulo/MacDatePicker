import Foundation
import MacDatePickerKit

/// A date as the field reads it: the segments of `DateFieldSegments` and the keys of
/// `DateFieldEditing`, inside the limits of the model.
struct DateFieldSource: FieldSource {
    let model: DateFieldView.Model
    let rule: DateFieldSegments

    init(model: DateFieldView.Model) {
        self.model = model
        rule = DateFieldSegments(
            date: model.date, elements: model.elements, calendar: model.calendar, locale: model.locale,
            timeZone: model.calendar.timeZone, format: model.format)
    }

    private var editing: DateFieldEditing { DateFieldEditing(rule) }

    var segments: [DateFieldSegments.Segment] { rule.segments }
    var isRightToLeft: Bool { rule.isRightToLeft }
    var text: String { rule.text }
    var isEmpty: Bool { model.isEmpty }
    var canBeEmpty: Bool { model.canBeEmpty }
    var start: FieldValue { .date(model.date) }
    var accessibilityValue: Any? { model.isEmpty ? nil : model.date }

    func possibleTexts(of part: DateFieldPart) -> Set<String> { rule.possibleTexts(of: part) }
    func placeholder(of part: DateFieldPart) -> String { rule.placeholder(of: part) }

    func part(from part: DateFieldPart, _ arrow: DateFieldEditing.Arrow, drawn: [DateFieldPart]) -> DateFieldPart? {
        editing.field(from: part, arrow, drawn: drawn)
    }

    func part(after part: DateFieldPart) -> DateFieldPart? { editing.field(after: part) }
    func part(before part: DateFieldPart) -> DateFieldPart? { editing.field(before: part) }

    func stepped(_ part: DateFieldPart, _ step: DateFieldStep) -> FieldValue {
        .date(editing.stepped(part, step, interval: model.minuteInterval, allowed: model.allowed))
    }

    func typing(_ character: Character, into part: DateFieldPart, after entry: FieldEntry?) -> FieldTyped? {
        editing.typing(character, into: part, after: own(entry), allowed: model.allowed).map { typed in
            FieldTyped(value: .date(typed.date), entry: typed.entry.map(FieldEntry.date))
        }
    }

    func value(typingLetter character: Character) -> FieldValue? {
        editing.dayPeriod(typing: character, allowed: model.allowed).map(FieldValue.date)
    }

    func isValue(_ entry: FieldEntry) -> Bool { own(entry).map(editing.isValue) ?? false }

    func committing(_ entry: FieldEntry) -> FieldValue {
        .date(own(entry).map { editing.date(committing: $0, allowed: model.allowed) } ?? model.date)
    }

    func deleting(in part: DateFieldPart, after entry: FieldEntry?) -> FieldEntry? {
        editing.deleting(in: part, after: own(entry)).map(FieldEntry.date)
    }

    func text(of entry: FieldEntry) -> String { own(entry).map(editing.text(of:)) ?? "" }

    func value(pasting text: String) -> FieldValue? { rule.date(pasting: text).map(FieldValue.date) }

    /// The digits as the date rule holds them.
    private func own(_ entry: FieldEntry?) -> DateFieldEditing.Entry? {
        guard case .date(let own)? = entry else { return nil }
        return own
    }

    /// The unit's own name where one exists, the two symbols for AM and PM, and the calendar's
    /// name for the era.
    func label(of part: DateFieldPart) -> String? {
        let unit: NSCalendar.Unit
        var one = DateComponents()
        switch part {
        // Foundation has no word for the weekday as a unit, and the day's name says what it is.
        case .weekday: return nil
        case .dayPeriod: return [model.calendar.amSymbol, model.calendar.pmSymbol].joined(separator: "/")
        case .era: return model.locale.localizedString(for: model.calendar.identifier)
        case .year: (unit, one.year) = (.year, 1)
        case .month: (unit, one.month) = (.month, 1)
        case .day: (unit, one.day) = (.day, 1)
        case .hour: (unit, one.hour) = (.hour, 1)
        case .minute: (unit, one.minute) = (.minute, 1)
        case .second: (unit, one.second) = (.second, 1)
        }
        return name(of: unit, one: one, calendar: model.calendar)
    }
}
