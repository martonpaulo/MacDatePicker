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
        /// The digits that wait for more, or `nil` when the segment is full and focus moves on.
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
    /// digit could only exceed its largest value, so a 4 in the month fills it at once. The value
    /// is clamped to the segment's range (the days of the month, the hours of the half day on a
    /// twelve-hour clock) and the date to the allowed dates. Any digit of the locale counts, such
    /// as an Arabic-Indic one. A character that is not a digit, or a segment that takes no digits
    /// (the era, AM and PM), gives `nil`.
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
        let next = isFull ? nil : Entry(field: field, value: value, count: count)
        // A leading zero waits for the next digit instead of becoming the smallest value.
        guard isFull || value >= range.lowerBound else { return Typed(date: segments.date, entry: next) }

        let clamped = min(max(value, range.lowerBound), range.upperBound)
        let stored = field == .hour && segments.usesTwelveHourClock ? clamped % ClockFace.hourCount : clamped
        let date = segments.replacing(field, with: stored) ?? segments.date
        return Typed(date: SelectionRules.clamp(date, to: allowed), entry: next)
    }

    private static let base = 10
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
        case .hour where segments.usesTwelveHourClock: return 1...ClockFace.hourCount
        case .era, .dayPeriod: return nil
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
        let forward = (arrow == .right) != segments.isRightToLeft
        guard let field, let index = fields.firstIndex(of: field) else {
            return forward ? fields.first : fields.last
        }
        let moved = index + (forward ? 1 : -1)
        return fields[(moved + fields.count) % fields.count]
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
