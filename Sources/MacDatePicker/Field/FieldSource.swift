import Foundation
import MacDatePickerKit

/// The value a change in the field gives. The view tells its owner, which sets the model.
enum FieldValue: Equatable {
    case date(Date)
    /// A length of time in seconds.
    case duration(TimeInterval)
}

/// The digits typed into the selected segment that are not final yet, as the rule of the field
/// holds them.
enum FieldEntry: Equatable {
    case date(DateFieldEditing.Entry)
    case duration(DurationField.Entry)

    /// The segment the digits are typed into.
    var field: DateFieldPart {
        switch self {
        case .date(let entry): entry.field
        case .duration(let entry): entry.part.field
        }
    }

    /// How many digits wait.
    var count: Int {
        switch self {
        case .date(let entry): entry.count
        case .duration(let entry): entry.count
        }
    }
}

/// What the field of the text styles reads from the rule it shows: its segments, and the value
/// each key gives. The view reads every rule through this one interface, so it holds the
/// measuring, the drawing, the keys, the typing state and the accessibility once.
///
/// A source is a value and changes nothing: each change gives a `FieldValue` for the owner.
protocol FieldSource {
    /// The runs of the text in reading order. A run without a field is fixed text.
    var segments: [DateFieldSegments.Segment] { get }
    var isRightToLeft: Bool { get }
    /// The whole text, as Copy writes it.
    var text: String { get }
    /// Whether the field holds no value and shows a placeholder in each segment.
    var isEmpty: Bool { get }
    /// Whether the person can clear the value.
    var canBeEmpty: Bool { get }
    /// The value the first step of an empty field gives.
    var start: FieldValue { get }
    /// The whole value for assistive technology, or nothing while the field is empty.
    var accessibilityValue: Any? { get }

    /// Every text a segment can show, so the view gives it one width for every value.
    func possibleTexts(of part: DateFieldPart) -> Set<String>
    func placeholder(of part: DateFieldPart) -> String
    /// The name of a segment for assistive technology, in words Foundation has.
    func label(of part: DateFieldPart) -> String?

    /// The segment an arrow key moves to. `drawn` holds the editable segments from left to right.
    func part(from part: DateFieldPart, _ arrow: DateFieldEditing.Arrow, drawn: [DateFieldPart]) -> DateFieldPart?
    /// The segment Tab moves to, or `nil` after the last, when the focus leaves the field.
    func part(after part: DateFieldPart) -> DateFieldPart?
    /// The segment Shift-Tab moves to, or `nil` before the first.
    func part(before part: DateFieldPart) -> DateFieldPart?
    /// Whether a typed character, such as a separator, moves to the next segment.
    func movesToNextPart(_ character: Character) -> Bool

    func stepped(_ part: DateFieldPart, _ step: DateFieldStep) -> FieldValue
    /// The outcome of one typed digit, or `nil` for a segment that takes no digit.
    func typing(_ character: Character, into part: DateFieldPart, after entry: FieldEntry?) -> FieldTyped?
    /// The value a typed letter gives anywhere in the field, such as the half of the day.
    func value(typingLetter character: Character) -> FieldValue?
    /// Whether waiting digits are a value of their segment.
    func isValue(_ entry: FieldEntry) -> Bool
    /// The value that waiting digits give when they become final.
    func committing(_ entry: FieldEntry) -> FieldValue
    /// The digits a segment shows after Delete removes its last one, or `nil` for a segment that
    /// is not written in digits.
    func deleting(in part: DateFieldPart, after entry: FieldEntry?) -> FieldEntry?
    /// The text a segment shows for waiting digits.
    func text(of entry: FieldEntry) -> String
    /// The value a pasted text gives, or `nil` when the text is no value of the field.
    func value(pasting text: String) -> FieldValue?
}

/// The outcome of one typed digit: the value with it, and the digits that wait for more.
struct FieldTyped {
    let value: FieldValue
    let entry: FieldEntry?
}

extension FieldSource {
    /// The editable segments in reading order.
    var parts: [DateFieldPart] { segments.compactMap(\.field) }

    /// A date and a length of time move on at the same separators.
    func movesToNextPart(_ character: Character) -> Bool { DateFieldEditing.movesToNextSegment(character) }

    /// The name of a unit of time in words Foundation has: «1 day» without its number.
    func name(of unit: NSCalendar.Unit, one: DateComponents, calendar: Calendar) -> String? {
        DateComponentsFormatter.name(of: unit, one: one, calendar: calendar)
    }
}

extension DateComponentsFormatter {
    /// The name of a unit of time in words Foundation has: «1 day» without its number. The field's
    /// segments and the clock's hands read it.
    static func name(of unit: NSCalendar.Unit, one: DateComponents, calendar: Calendar) -> String? {
        let formatter = DateComponentsFormatter()
        formatter.calendar = calendar
        formatter.unitsStyle = .full
        formatter.allowedUnits = unit
        return formatter.string(from: one)?.filter { !$0.isNumber }.trimmingCharacters(in: .whitespaces)
    }
}
