import Foundation

/// The keyboard rules of the text styles' field, on top of its segments: stepping a segment, typing
/// digits into it, and moving between segments, as in the native `NSDatePicker` field.
///
/// Every rule returns a new date or a field to focus and changes nothing itself. It formats
/// nothing, so it is cheap on each key press; the view makes a new `DateFieldSegments` only to
/// redraw the text.
package struct DateFieldEditing: Equatable, Sendable {
    /// The digits typed into a segment that do not fill it yet, such as the 1 of a month that can
    /// become 10, 11 or 12.
    package struct Entry: Equatable, Sendable {
        package let field: DateFieldSegments.Field
        package let value: Int
        package let count: Int
    }

    /// The outcome of one typed digit.
    package struct Typed: Equatable, Sendable {
        /// The date with the typed value, clamped to its segment and to the allowed dates.
        package let date: Date
        /// The digits that wait for more, or `nil` when the value is complete.
        package let entry: Entry?
    }

    /// An arrow key in the field, by where it points on the screen.
    package enum Arrow: Sendable {
        case left
        case right
    }

    package let segments: DateFieldSegments

    package init(_ segments: DateFieldSegments) { self.segments = segments }

    // MARK: - Stepping

    /// The date with one segment stepped up or down, carrying into the next larger segment as the
    /// native field does. The minute steps by the minute interval, an extension whose
    /// default of 1 is the native step.
    package func stepped(
        _ field: DateFieldSegments.Field,
        _ step: DateFieldSegments.Step,
        interval: MinuteInterval = .standard,
        allowed: ClosedRange<Date>? = nil
    ) -> Date {
        guard field == .minute, interval != .standard else { return segments.stepped(field, step, allowed: allowed) }
        var minute = segments.value(of: .minute)
        for _ in interval.allowedMinutes {
            minute = interval.stepping(minute, step)
            if let candidate = segments.replacing(.minute, with: minute), allowed?.contains(candidate) ?? true {
                return candidate
            }
        }
        return segments.date
    }

    // MARK: - Typing

    /// The date after a digit is typed into a segment.
    ///
    /// Digits fill a segment from the left: a day, a month, an hour, a minute or a second takes
    /// two, and a year four. A segment is full when it holds that many digits or when one more
    /// digit could only exceed its largest value, so a 4 in the month fills it at once. A digit
    /// after the first that makes no value of the segment is dropped, as in the native field: 1
    /// then 3 in the month leaves the 1 waiting. The date is moved inside the allowed dates. Any
    /// digit of the locale counts, such as an Arabic-Indic one. A character that is not a digit,
    /// or a segment that takes no digits (the era, AM and PM), gives `nil`.
    package func typing(
        _ character: Character,
        into field: DateFieldSegments.Field,
        after entry: Entry? = nil,
        allowed: ClosedRange<Date>? = nil
    ) -> Typed? {
        guard let digit = character.wholeNumberValue, Self.digits.contains(digit), let range = typedRange(of: field)
        else { return nil }
        let previous = entry?.field == field ? entry : nil
        let value = (previous?.value ?? 0) * Self.base + digit
        let count = (previous?.count ?? 0) + 1
        let isFull = count >= Self.digitCount(of: range.upperBound) || value * Self.base > range.upperBound
        if let previous, value > range.upperBound || (isFull && value < range.lowerBound) {
            return Typed(date: date(committing: previous, allowed: allowed), entry: previous)
        }
        let next = isFull ? nil : Entry(field: field, value: value, count: count)
        // A leading zero waits for the next digit instead of becoming the smallest value.
        guard isFull || value >= range.lowerBound else { return Typed(date: segments.date, entry: next) }
        let clamped = min(max(value, range.lowerBound), range.upperBound)
        return Typed(date: date(with: clamped, in: field, allowed: allowed), entry: next)
    }

    /// The date that waiting digits give when they become final: on a move to another segment, on
    /// Return, or when the native field's delay ends. Digits that are no value of the segment,
    /// such as a lone 0 in the month or no digit at all, keep the date.
    package func date(committing entry: Entry, allowed: ClosedRange<Date>? = nil) -> Date {
        guard isValue(entry) else { return segments.date }
        return date(with: entry.value, in: entry.field, allowed: allowed)
    }

    /// Whether waiting digits are a value of their segment, so making them final gives a date.
    package func isValue(_ entry: Entry) -> Bool {
        entry.count > 0 && typedRange(of: entry.field)?.contains(entry.value) == true
    }

    private func date(with value: Int, in field: DateFieldSegments.Field, allowed: ClosedRange<Date>?) -> Date {
        let stored = field == .hour && segments.usesTwelveHourClock ? value % ClockFace.hourCount : value
        return SelectionRules.clamp(segments.replacing(field, with: stored) ?? segments.date, to: allowed)
    }

    /// The digits a segment shows after Delete removes its last one: 17 becomes 1, then nothing.
    /// The date changes only when those digits become final. A segment that is not written in
    /// digits, such as AM and PM or a month's name, gives `nil`.
    package func deleting(in field: DateFieldSegments.Field, after entry: Entry? = nil) -> Entry? {
        guard typedRange(of: field) != nil else { return nil }
        if let entry, entry.field == field {
            return Entry(field: field, value: entry.value / Self.base, count: max(entry.count - 1, 0))
        }
        guard let text = text(of: field), let values = DateFieldDigits.values(of: text), !values.isEmpty else {
            return nil
        }
        let value = values.reduce(0) { $0 * Self.base + $1 }
        return Entry(field: field, value: value / Self.base, count: values.count - 1)
    }

    /// The text a segment shows for waiting digits, in the digits of the locale.
    package func text(of entry: Entry) -> String {
        DateFieldDigits.text(of: entry.value, count: entry.count, like: text(of: entry.field) ?? "")
    }

    private func text(of field: DateFieldSegments.Field) -> String? {
        segments.segments.first { $0.field == field }?.text
    }

    /// Whether a character moves the selection to the next segment: the native field takes these
    /// six for every locale, whatever its own separator is.
    package static func movesToNextSegment(_ character: Character) -> Bool {
        nextSegmentCharacters.contains(character)
    }

    private static let nextSegmentCharacters = "/-.,: "

    /// The date after a letter is typed anywhere in a field with an AM/PM segment: the first
    /// letter of the locale's AM or PM symbol sets that half of the day, capital or not. Any
    /// other letter, a field without the segment, a locale whose two symbols start alike or a
    /// half of the day outside the allowed dates gives `nil`.
    package func dayPeriod(typing character: Character, allowed: ClosedRange<Date>? = nil) -> Date? {
        guard segments.usesTwelveHourClock, segments.fields.contains(.dayPeriod) else { return nil }
        let calendar = segments.calendar
        let initials = [calendar.amSymbol, calendar.pmSymbol].map { $0.first?.lowercased() }
        guard initials[0] != initials[1], let half = initials.firstIndex(of: character.lowercased()),
            let date = segments.replacing(.dayPeriod, with: half), allowed?.contains(date) ?? true
        else { return nil }
        return date
    }

    private static let base = DateFieldDigits.base
    private static let digits = 0..<base
    /// The years a field can type: up to four digits, as the native field.
    private static let typedYears = 1...9_999

    private static func digitCount(of value: Int) -> Int {
        var count = 1
        var rest = value / base
        while rest > 0 {
            count += 1
            rest /= base
        }
        return count
    }

    /// The values a person can type into a segment, as the field shows them.
    private func typedRange(of field: DateFieldSegments.Field) -> ClosedRange<Int>? {
        switch field {
        case .year: return Self.typedYears
        // A `K` hour, as in Japanese, counts 0 to 11; an `h` hour counts 1 to 12.
        case .hour where segments.usesTwelveHourClock:
            return segments.countsHoursFromZero ? 0...(ClockFace.hourCount - 1) : 1...ClockFace.hourCount
        case .era, .dayPeriod, .weekday: return nil
        case .day, .month, .hour, .minute, .second:
            guard let cycle = segments.cycle(of: field), !cycle.isEmpty else { return nil }
            return cycle.lowerBound...(cycle.upperBound - 1)
        }
    }

    // MARK: - Moving

    /// The segment an arrow key moves to from `field`, or the first segment on that side when no
    /// segment is focused. Arrows follow the screen, so in a right-to-left field the right arrow
    /// goes back in reading order. At the last segment on a side the focus wraps to the other end, as
    /// in the native field.
    package func field(from field: DateFieldSegments.Field?, _ arrow: Arrow) -> DateFieldSegments.Field? {
        let fields = segments.fields
        return self.field(from: field, arrow, drawn: segments.isRightToLeft ? fields.reversed() : fields)
    }

    /// The same move when the view knows where each segment is drawn: `drawn` holds the editable
    /// segments from left to right. A right-to-left field keeps its numbers left to right, so its
    /// picture is not its reading order reversed.
    package func field(
        from field: DateFieldSegments.Field?,
        _ arrow: Arrow,
        drawn: [DateFieldSegments.Field]
    ) -> DateFieldSegments.Field? {
        guard let field, let index = drawn.firstIndex(of: field) else {
            return arrow == .right ? drawn.first : drawn.last
        }
        let moved = index + (arrow == .right ? 1 : -1)
        return drawn[(moved + drawn.count) % drawn.count]
    }

    /// The segment after `field` in reading order, as Tab gives it, or `nil` after the last, when
    /// the focus leaves the field.
    package func field(after field: DateFieldSegments.Field?) -> DateFieldSegments.Field? {
        let fields = segments.fields
        guard let field, let index = fields.firstIndex(of: field) else { return fields.first }
        return fields.indices.contains(index + 1) ? fields[index + 1] : nil
    }

    /// The segment before `field` in reading order, as Shift-Tab gives it, or `nil` before the
    /// first.
    package func field(before field: DateFieldSegments.Field?) -> DateFieldSegments.Field? {
        let fields = segments.fields
        guard let field, let index = fields.firstIndex(of: field) else { return fields.last }
        return index > 0 ? fields[index - 1] : nil
    }
}
