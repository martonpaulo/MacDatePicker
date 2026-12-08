import Foundation

/// A length of time from 0 to a stated longest, shown and edited as hours, minutes and seconds in a
/// field with a stepper. A capability that developers ask for and neither native control offers,
/// off by default.
///
/// The value is in seconds, as `TimeInterval`, always a whole number of seconds with its minutes on
/// the minute interval. A step carries into the next larger part and stops at 0 and at the
/// longest, never wrapping. The text, its separators and its digits come from Foundation's
/// `Duration.TimeFormatStyle` in the locale, so `1:02:03` in English is `1.02.03` in Finnish.
package struct DurationField: Equatable, Sendable {
    /// One editable part of the duration, in reading order.
    package enum Part: Equatable, Sendable, CaseIterable {
        case hours
        case minutes
        case seconds
    }

    /// One run of the field's text. A segment without a part is a separator.
    package struct Segment: Equatable, Sendable {
        package let part: Part?
        package let text: String
    }

    /// The digits typed into a part that do not fill it yet, such as the 1 of a minute that can
    /// become 10 to 19.
    package struct Entry: Equatable, Sendable {
        package let part: Part
        package let value: Int
        package let count: Int
    }

    /// The outcome of one typed digit.
    package struct Typed: Equatable, Sendable {
        /// The field with the typed value, clamped to its part and to the longest duration.
        package let field: DurationField
        /// The digits that wait for more, or `nil` when the value is complete.
        package let entry: Entry?
    }

    package static let secondsPerMinute = 60
    package static let secondsPerHour = MinuteInterval.minutesPerHour * secondsPerMinute
    /// 23 hours 59 minutes 59 seconds: one second short of a day.
    package static let defaultLongest = TimeInterval(24 * secondsPerHour - 1)
    /// 9,999 hours 59 minutes 59 seconds, so the hours take at most four digits, as a typed year.
    package static let largestLongest = TimeInterval(9_999 * secondsPerHour + secondsPerHour - 1)

    /// The duration in seconds.
    package let duration: TimeInterval
    /// The longest duration the field allows, with its minutes on the interval.
    package let longest: TimeInterval
    package let interval: MinuteInterval
    /// The field's text in the locale's order, separators and digits.
    package let segments: [Segment]
    package let isRightToLeft: Bool
    package let locale: Locale

    /// A duration of `seconds`, kept from 0 to `longest` and moved down to a whole second and to a
    /// minute on the interval, with its seconds kept. A value that is not a number gives 0. A
    /// `longest` that is not a finite number of 0 or more gives the default of 23:59:59, and one
    /// over 9,999 hours gives 9,999:59:59.
    package init(
        seconds: TimeInterval = 0, longest: TimeInterval = defaultLongest, interval: MinuteInterval = .standard,
        locale: Locale = .current
    ) {
        let validLongest = longest.isFinite && longest >= 0 ? min(longest, Self.largestLongest) : Self.defaultLongest
        let limit = Self.onInterval(Int(validLongest), interval)
        let value = seconds.isNaN ? 0 : min(max(seconds, 0), TimeInterval(limit))
        self.duration = TimeInterval(Self.onInterval(Int(value), interval))
        self.longest = TimeInterval(limit)
        self.interval = interval
        self.locale = locale
        self.isRightToLeft = locale.language.characterDirection == .rightToLeft
        self.segments = Self.segments(of: Int(duration), locale: locale)
    }

    package var hours: Int { Int(duration) / Self.secondsPerHour }
    package var minutes: Int { Int(duration) % Self.secondsPerHour / Self.secondsPerMinute }
    package var seconds: Int { Int(duration) % Self.secondsPerMinute }

    /// The editable parts, in the order the field shows them.
    package var parts: [Part] { segments.compactMap(\.part) }

    /// The whole text the field shows.
    package var text: String { segments.map(\.text).joined() }

    /// The value of one part.
    package func value(of part: Part) -> Int {
        switch part {
        case .hours: hours
        case .minutes: minutes
        case .seconds: seconds
        }
    }

    // MARK: - Stepping

    /// The field with one part stepped up or down: an hour, the minute interval or a second. A
    /// step carries into the next larger part, so a second after 0:00:59 gives 0:01:00, and stops
    /// at 0 and at the longest duration.
    package func stepped(_ part: Part, _ step: DateFieldSegments.Step) -> Self {
        let unit: Int
        switch part {
        case .hours: unit = Self.secondsPerHour
        case .minutes: unit = interval.minutes * Self.secondsPerMinute
        case .seconds: unit = 1
        }
        return with(seconds: duration + TimeInterval(step.rawValue * unit))
    }

    // MARK: - Typing

    /// The field after a digit is typed into a part.
    ///
    /// Digits fill a part from the left, as in the date field: the minutes and the seconds take
    /// two, and the hours as many as the longest duration's hours. A part is full when it holds
    /// that many digits or when one more digit could only exceed its largest value, so a 7 in the
    /// minutes fills them at once. A digit after the first that makes no value of the part is
    /// dropped. The value is kept inside the longest duration. Any digit of the locale counts. A
    /// character that is not a digit gives `nil`.
    package func typing(_ character: Character, into part: Part, after entry: Entry? = nil) -> Typed? {
        guard let digit = character.wholeNumberValue, (0..<DateFieldDigits.base).contains(digit) else { return nil }
        let largest = largestValue(of: part)
        let previous = entry?.part == part ? entry : nil
        let value = (previous?.value ?? 0) * DateFieldDigits.base + digit
        let count = (previous?.count ?? 0) + 1
        if let previous, value > largest { return Typed(field: committing(previous), entry: previous) }
        let isFull = count >= digitCount(of: part) || value * DateFieldDigits.base > largest
        return Typed(
            field: replacing(part, with: value), entry: isFull ? nil : Entry(part: part, value: value, count: count))
    }

    /// The field that waiting digits give when they become final. No digit at all keeps the value.
    package func committing(_ entry: Entry) -> Self {
        entry.count > 0 ? replacing(entry.part, with: entry.value) : self
    }

    /// The digits a part shows after Delete removes its last one: 17 becomes 1, then nothing. The
    /// value changes only when those digits become final.
    package func deleting(in part: Part, after entry: Entry? = nil) -> Entry {
        let current = entry?.part == part ? entry : nil
        let value = current?.value ?? value(of: part)
        let count = current?.count ?? text(of: part).count
        return Entry(part: part, value: value / DateFieldDigits.base, count: max(count - 1, 0))
    }

    /// The text a part shows for waiting digits, in the digits of the locale.
    package func text(of entry: Entry) -> String {
        DateFieldDigits.text(of: entry.value, count: entry.count, like: text(of: entry.part))
    }

    // MARK: - Widths

    /// How many digits a part takes: two for the minutes and the seconds, and the digits of the
    /// longest duration's hours for the hours.
    package func digitCount(of part: Part) -> Int {
        part == .hours ? String(largestValue(of: .hours)).count : Self.minuteAndSecondDigits
    }

    private static let minuteAndSecondDigits = 2

    /// Every text a part can show, each as wide as its widest value, so a view gives the part one
    /// width for every value.
    package func possibleTexts(of part: Part) -> Set<String> {
        DateFieldDigits.everyDigit(filling: text(of: part), fewest: digitCount(of: part))
    }

    // MARK: - Private

    private func text(of part: Part) -> String { segments.first { $0.part == part }?.text ?? "" }

    private func largestValue(of part: Part) -> Int {
        part == .hours ? Int(longest) / Self.secondsPerHour : Self.secondsPerMinute - 1
    }

    private func replacing(_ part: Part, with value: Int) -> Self {
        let clamped = min(value, largestValue(of: part))
        var parts = (hours: hours, minutes: minutes, seconds: seconds)
        switch part {
        case .hours: parts.hours = clamped
        case .minutes: parts.minutes = clamped
        case .seconds: parts.seconds = clamped
        }
        let total = parts.hours * Self.secondsPerHour + parts.minutes * Self.secondsPerMinute + parts.seconds
        return with(seconds: TimeInterval(total))
    }

    private func with(seconds: TimeInterval) -> Self {
        Self(seconds: seconds, longest: longest, interval: interval, locale: locale)
    }

    /// A whole number of seconds with its minutes moved down to the interval and its seconds kept.
    private static func onInterval(_ seconds: Int, _ interval: MinuteInterval) -> Int {
        let minutes = seconds % secondsPerHour / secondsPerMinute
        return seconds - (minutes % interval.minutes) * secondsPerMinute
    }

    /// The locale's text of a duration, split into its digit runs, which are the hours, the
    /// minutes and the seconds in that order, and the separators between them.
    private static func segments(of seconds: Int, locale: Locale) -> [Segment] {
        // No grouping separator: in 1,234 hours it would read as the end of the hours.
        let text = Duration.seconds(seconds).formatted(
            .time(pattern: .hourMinuteSecond).grouping(.never).locale(locale))
        var segments: [Segment] = []
        var parts = Part.allCases[...]
        var run = ""
        var runIsDigits = false
        func flush() {
            guard !run.isEmpty else { return }
            segments.append(Segment(part: runIsDigits ? parts.popFirst() : nil, text: run))
            run = ""
        }
        for character in text {
            let isDigit = DateFieldDigits.values(of: String(character)) != nil
            if isDigit != runIsDigits { flush() }
            runIsDigits = isDigit
            run.append(character)
        }
        flush()
        return segments
    }
}

// MARK: - The field view

extension DurationField.Part {
    /// The part as the field of the text styles names its segments.
    package var field: DateFieldSegments.Field {
        switch self {
        case .hours: .hour
        case .minutes: .minute
        case .seconds: .second
        }
    }

    /// The part a segment of the field edits, or `nil` for a segment a duration lacks.
    package init?(_ field: DateFieldSegments.Field) {
        guard let part = Self.allCases.first(where: { $0.field == field }) else { return nil }
        self = part
    }
}

extension DurationField {
    /// The text as the runs the field of the text styles draws, so one view shows a date and a
    /// duration.
    package var fieldSegments: [DateFieldSegments.Segment] {
        segments.map { DateFieldSegments.Segment(field: $0.part?.field, text: $0.text, symbol: nil) }
    }

    /// The field with the duration a pasted text names: hours, minutes and seconds as three runs
    /// of digits, of this locale or Latin, whatever stands between them, kept inside the longest
    /// duration. A text with another count of runs, or with 60 or more minutes or seconds, gives
    /// `nil`.
    package func pasting(_ text: String) -> Self? {
        var runs: [Int] = []
        var isInRun = false
        for character in text {
            guard let digit = character.wholeNumberValue, digit < DateFieldDigits.base else {
                isInRun = false
                continue
            }
            if isInRun {
                runs[runs.count - 1] = runs[runs.count - 1] * DateFieldDigits.base + digit
            } else {
                runs.append(digit)
            }
            isInRun = true
            // More digits than the longest hours have name no duration, and would overflow.
            guard runs[runs.count - 1] <= Int(Self.largestLongest) else { return nil }
        }
        guard runs.count == Part.allCases.count, runs[1] < Self.secondsPerMinute, runs[2] < Self.secondsPerMinute
        else { return nil }
        return with(seconds: TimeInterval(runs[0] * Self.secondsPerHour + runs[1] * Self.secondsPerMinute + runs[2]))
    }
}
