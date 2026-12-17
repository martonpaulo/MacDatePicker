import Foundation

/// The elements a date picker shows, with the raw values of `NSDatePicker.ElementFlags`, so the
/// control converts between the two without a table.
package struct DatePickerElements: OptionSet, Hashable, Sendable {
    package let rawValue: UInt

    package init(rawValue: UInt) { self.rawValue = rawValue }

    package static let hourMinute = Self(rawValue: 0x000C)
    package static let hourMinuteSecond = Self(rawValue: 0x000E)
    package static let yearMonth = Self(rawValue: 0x00C0)
    package static let yearMonthDay = Self(rawValue: 0x00E0)
    package static let era = Self(rawValue: 0x0100)
}

/// How the field writes a date where an app wants something else than the locale's own layout,
/// which is all the native field has. Every choice is off by default, and the order, the
/// separators and the words stay the locale's own.
package struct DateFieldFormat: Equatable, Sendable {
    package enum HourCycle: Sendable {
        case twelveHour
        case twentyFourHour
    }

    package enum Weekday: Sendable {
        case abbreviated
        case wide
    }

    /// Whether the day, the month and the hour have two digits. With `nil` the day and the month
    /// have two, so a date always fills the field, and the hour keeps the locale's own (#188).
    package var leadingZeros: Bool?
    /// The weekday beside a date with its day, or `nil` for none.
    package var weekday: Weekday?
    /// The clock of the hour. `nil` keeps the locale's and the person's own.
    package var hourCycle: HourCycle?
    /// Whether the date is the year alone.
    package var showsYearAlone: Bool

    package init(
        leadingZeros: Bool? = nil, weekday: Weekday? = nil, hourCycle: HourCycle? = nil, showsYearAlone: Bool = false
    ) {
        self.leadingZeros = leadingZeros
        self.weekday = weekday
        self.hourCycle = hourCycle
        self.showsYearAlone = showsYearAlone
    }

    /// The default layout: nothing chosen.
    package static let native = Self()

    /// The symbols a leading zero applies to, when they are written in digits.
    private static let paddedDate = "dML"
    private static let paddedHour = "hHkK"
    private static let paddedLength = 2

    /// A symbol of the locale's pattern with the leading zero chosen: `d` or `dd`. A month's name
    /// (`MMM`) and the symbols that always have two digits stay as they are.
    func applied(to symbol: String) -> String {
        guard let letter = symbol.first, symbol.count <= Self.paddedLength else { return symbol }
        let isDate = Self.paddedDate.contains(letter)
        guard isDate || Self.paddedHour.contains(letter), let pads = leadingZeros ?? (isDate ? true : nil) else {
            return symbol
        }
        return String(repeating: letter, count: pads ? Self.paddedLength : 1)
    }
}

/// The text styles' field for one date: its segments in the locale's order, and the date that
/// stepping one segment up or down gives.
///
/// The pattern comes from Foundation for the elements, the calendar and the locale, so the order,
/// the separators and the digits are the locale's own. The segments are in reading order; for a
/// right-to-left locale the view lays them out from the right.
package struct DateFieldSegments: Equatable, Sendable {
    /// What an editable segment changes.
    package enum Field: Hashable, Sendable, CaseIterable {
        case day
        case month
        case year
        case era
        case hour
        case minute
        case second
        case dayPeriod
        /// The name of the day, shown only by a format that asks for it. A step moves the day.
        case weekday
    }

    /// One run of the field's text. A segment without a field is a separator.
    package struct Segment: Equatable, Sendable {
        package let field: Field?
        package let text: String
        /// The date format symbol of an editable segment, such as `mm`.
        let symbol: String?
    }

    /// The direction of a step, as the stepper's arrows and the arrow keys give it.
    package enum Step: Int, Sendable {
        case down = -1
        case up = 1
    }

    package let segments: [Segment]
    package let isRightToLeft: Bool
    /// Whether the hour segment counts on a twelve-hour clock beside an AM/PM segment.
    package let usesTwelveHourClock: Bool
    /// The date format pattern the segments were made from, which a pasted text is read with.
    let pattern: String
    let date: Date
    let calendar: Calendar

    /// The editable fields, in the order the field shows them.
    package var fields: [Field] { segments.compactMap(\.field) }

    package init(
        date: Date, elements: DatePickerElements, calendar: Calendar, locale: Locale, timeZone: TimeZone,
        format: DateFieldFormat = .native
    ) {
        var calendar = calendar
        calendar.locale = locale
        calendar.timeZone = timeZone
        self.date = date
        self.calendar = calendar
        isRightToLeft = locale.language.characterDirection == .rightToLeft

        let formatter = DateFormatter.picker(calendar: calendar, locale: locale)
        let template = Self.template(for: elements, format: format)
        if template.isEmpty {
            segments = []
            usesTwelveHourClock = false
            pattern = ""
            return
        }
        formatter.setLocalizedDateFormatFromTemplate(template)
        let localized = formatter.dateFormat ?? ""
        usesTwelveHourClock = DateFormatter.usesTwelveHourClock(localized)
        var applied = ""
        let isRightToLeft = isRightToLeft
        segments = DatePatternToken.tokens(of: localized).flatMap { token in
            switch token {
            case .literal(let text):
                applied += "'" + text.replacing("'", with: "''") + "'"
                let runs = isRightToLeft ? Self.spaceRuns(of: text) : [text]
                return runs.map { Segment(field: nil, text: $0, symbol: nil) }
            case .symbol(let written):
                let symbol = format.applied(to: written)
                applied += symbol
                formatter.dateFormat = symbol
                let field = symbol.first.flatMap { Self.fields[$0] }
                return [Segment(field: field, text: formatter.string(from: date), symbol: field == nil ? nil : symbol)]
            }
        }
        pattern = applied
    }

    /// A separator cut where spaces start and end, as `، ` into `،` and ` `. A right-to-left line
    /// places each part where the bidirectional algorithm puts it, so the Arabic comma stays
    /// beside the date it follows, as in the native field; drawn as one text, the space came
    /// first. A mark of direction, such as U+200F, stays with the text before it.
    static func spaceRuns(of text: String) -> [String] {
        var runs: [String] = []
        var run = ""
        var isSpace: Bool?
        for character in text {
            let isMark = character.unicodeScalars.allSatisfy { $0.properties.generalCategory == .format }
            let space = character.isWhitespace
            if !isMark, let isSpace, isSpace != space {
                runs.append(run)
                run = ""
            }
            if !isMark { isSpace = space }
            run.append(character)
        }
        if !run.isEmpty { runs.append(run) }
        return runs
    }

    /// The date with one field moved a step up or down.
    ///
    /// A step carries into the next larger field, as in the native field: the month after 12 is
    /// the first of the next year, the day after the month's last is the first of the next month,
    /// the minute after 59 moves the hour. A day that the new month or year lacks becomes that
    /// month's last day. The result is moved inside the allowed dates, so a step at a limit stays
    /// on the limit. Only the AM/PM symbol and the era stay inside their own values: they wrap,
    /// skip a value that does not exist or is not allowed, and keep the date when no other is.
    package func stepped(_ field: Field, _ step: Step, allowed: ClosedRange<Date>? = nil) -> Date {
        guard field == .dayPeriod || field == .era else {
            let moved = calendar.date(byAdding: Self.unit(of: field), value: step.rawValue, to: date) ?? date
            return SelectionRules.clamp(moved, to: allowed)
        }
        let current = value(of: field)
        guard let cycle = cycle(of: field) else { return date }
        for distance in 1..<max(cycle.count, 1) {
            let offset = current - cycle.lowerBound + distance * step.rawValue
            let wrapped = cycle.lowerBound + ((offset % cycle.count) + cycle.count) % cycle.count
            if let candidate = replacing(field, with: wrapped), allowed?.contains(candidate) ?? true {
                return candidate
            }
        }
        return date
    }

    // MARK: - Widths

    /// How many times the largest count of a unit is walked to meet each of its texts: two months
    /// of days hold a whole longest month, and three years of months hold a leap month.
    private static let walkedCycles: [Field: Int] = [.day: 2, .month: 3]
    /// The fewest digits a year is measured with: four, or two in the Japanese calendar, whose
    /// eras last a reign each. The native field keeps four for the Republic of China calendar,
    /// whose era also counts from 1, measured on macOS 27.2
    /// ([#42](https://github.com/martonpaulo/MacDatePicker/issues/42)).
    private static let yearDigits = (plain: 4, japanese: 2)

    private var fewestYearDigits: Int {
        calendar.identifier == .japanese ? Self.yearDigits.japanese : Self.yearDigits.plain
    }

    /// Every text an editable segment can show, so a view gives the segment the width of its
    /// widest text and the field keeps one size for every date. It formats each value once, so a
    /// view asks only when the calendar, the locale or the elements change. A year written in
    /// letters, as in Hebrew, gives only its text for this date.
    package func possibleTexts(of field: Field) -> Set<String> {
        guard let segment = segments.first(where: { $0.field == field }), let symbol = segment.symbol else { return [] }
        if field == .year { return DateFieldDigits.everyDigit(filling: segment.text, fewest: fewestYearDigits) }
        let key = PossibleTexts.Key(calendar: calendar, symbol: symbol, field: field)
        return PossibleTexts.shared.texts(for: key) { formattedTexts(of: field, symbol: symbol) }.union([segment.text])
    }

    /// The texts of a part that is not the year, each formatted once. They do not change with
    /// the date: the walk meets every value of the part.
    private func formattedTexts(of field: Field, symbol: String) -> Set<String> {
        if field == .era, calendar.identifier == .japanese { return modernJapaneseEraNames() }
        let formatter = DateFormatter.picker(calendar: calendar, locale: calendar.locale ?? .current)
        formatter.dateFormat = symbol
        let dates: [Date]
        if field == .era {
            let eras = calendar.maximumRange(of: .era) ?? 0..<0
            dates = eras.compactMap { calendar.date(from: DateComponents(era: $0, year: 1, month: 1, day: 1)) }
        } else {
            let unit = Self.unit(of: field)
            let count = (calendar.maximumRange(of: unit)?.count ?? 0) * (Self.walkedCycles[field] ?? 1)
            dates = (0..<count).compactMap { calendar.date(byAdding: unit, value: $0, to: date) }
        }
        return Set(dates.map(formatter.string(from:)))
    }

    /// The texts the era of the Japanese calendar is measured with: the names of the eras since
    /// Meiji, in Japanese, which are two ideographs each, whatever the locale. The native field
    /// keeps that room, measured on macOS 27.2 in `ja_JP` and in `en_US`, and not the room of the
    /// widest of all the eras, whose names have up to four ideographs
    /// ([#42](https://github.com/martonpaulo/MacDatePicker/issues/42)). The eras since Meiji are
    /// the ones whose narrow name is one letter; an older era's narrow name is its whole name.
    ///
    /// Each era is read on the last day of its first year: an era starts during its first year,
    /// so its first of January can still be in the era before, as Reiwa's is in Heisei.
    private func modernJapaneseEraNames() -> Set<String> {
        let eras = calendar.maximumRange(of: .era) ?? 0..<0
        let dates = eras.compactMap { era in
            calendar.date(from: DateComponents(era: era, year: 1, month: Self.lastMonth, day: Self.lastDay))
        }
        let japanese = Locale(languageCode: .japanese)
        let narrow = DateFormatter.picker(calendar: calendar, locale: japanese)
        narrow.dateFormat = Self.narrowEra
        let name = DateFormatter.picker(calendar: calendar, locale: japanese)
        name.dateFormat = Self.abbreviatedEra
        return Set(dates.filter { narrow.string(from: $0).count == 1 }.map(name.string(from:)))
    }

    private static let narrowEra = "GGGGG"
    private static let abbreviatedEra = "G"
    /// The last day of a year of the Japanese calendar, whose months are the Gregorian ones.
    private static let lastMonth = 12
    private static let lastDay = 31

    // MARK: - Copy and paste

    /// The whole text the field shows, which Copy gives.
    package var text: String { segments.map(\.text).joined() }

    /// The date a pasted text gives, or `nil` when the text is no date.
    ///
    /// The text is read in the field's own format, as Copy writes it, and as ISO 8601: a date
    /// (`2026-12-08`) or a date and time with a time zone (`2026-12-08T14:30:00Z`). Only the
    /// parts the field shows change: a date pasted into a field of a date alone keeps the time.
    /// The caller moves the result inside its limits.
    package func date(pasting text: String) -> Date? {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !segments.isEmpty else { return nil }
        let shown = Set(fields.map(Self.unit(of:)))
        let formatter = DateFormatter.picker(calendar: calendar, locale: calendar.locale ?? .current)
        formatter.dateFormat = pattern
        if let own = formatter.date(from: text) { return taking(shown, from: own) }
        let iso = ISO8601DateFormatter()
        iso.timeZone = calendar.timeZone
        for options: ISO8601DateFormatter.Options in [
            [.withInternetDateTime, .withFractionalSeconds], .withInternetDateTime,
        ] {
            iso.formatOptions = options
            if let instant = iso.date(from: text) { return taking(shown, from: instant) }
        }
        iso.formatOptions = .withFullDate
        return iso.date(from: text).map { taking(shown.filter(DaySelection.dayUnits.contains), from: $0) }
    }

    /// The field's date with the units given taken from another date. A day the new month lacks
    /// becomes that month's last day.
    private func taking(_ units: Set<Calendar.Component>, from other: Date) -> Date {
        let all: Set<Calendar.Component> = [.era, .year, .month, .day, .hour, .minute, .second, .nanosecond]
        var parts = calendar.dateComponents(all, from: date)
        let pasted = calendar.dateComponents(units, from: other)
        for unit in units { parts.setValue(pasted.value(for: unit), for: unit) }
        if !units.contains(.day), let day = parts.day {
            parts.day = 1
            let days = calendar.date(from: parts).flatMap { calendar.range(of: .day, in: .month, for: $0) }
            parts.day = min(day, (days?.upperBound ?? day + 1) - 1)
        }
        return date(keepingOccurrence: parts) ?? other
    }

    // MARK: - No date

    private static let placeholderMark: Character = "-"
    /// The dashes of a segment that is not a year: the two digits of a day, a month or a time.
    private static let placeholderLength = 2

    /// What an editable segment shows while the field holds no date: one dash for each digit the
    /// segment is measured with, so four for a year (two in the Japanese calendar) and two for every
    /// other segment. It is no
    /// word, so it needs no translation.
    package func placeholder(of field: Field) -> String {
        String(repeating: Self.placeholderMark, count: field == .year ? fewestYearDigits : Self.placeholderLength)
    }

    // MARK: - Pattern

    /// The date format symbols of each field, from the Unicode date field symbol table.
    private static let fields: [Character: Field] = [
        "G": .era,
        "y": .year, "Y": .year, "u": .year, "U": .year, "r": .year,
        "M": .month, "L": .month,
        "d": .day,
        "E": .weekday, "e": .weekday, "c": .weekday,
        "h": .hour, "H": .hour, "k": .hour, "K": .hour,
        "m": .minute,
        "s": .second,
        "a": .dayPeriod, "b": .dayPeriod, "B": .dayPeriod,
    ]

    private static func template(for elements: DatePickerElements, format: DateFieldFormat) -> String {
        var template = elements.contains(.era) ? "G" : ""
        if format.showsYearAlone, elements.contains(.yearMonth) {
            template += "y"
        } else if elements.contains(.yearMonthDay) {
            template += "yMd"
            switch format.weekday {
            case .abbreviated?: template += "EEE"
            case .wide?: template += "EEEE"
            case nil: break
            }
        } else if elements.contains(.yearMonth) {
            template += "yM"
        }
        // `j` is the hour of the locale and of the person's own setting.
        let hour: String
        switch format.hourCycle {
        case .twelveHour?: hour = "h"
        case .twentyFourHour?: hour = "H"
        case nil: hour = "j"
        }
        if elements.contains(.hourMinuteSecond) {
            template += hour + "mmss"
        } else if elements.contains(.hourMinute) {
            template += hour + "mm"
        }
        return template
    }

    // MARK: - Stepping

    private static let dayPeriods = 0..<2

    func value(of field: Field) -> Int {
        switch field {
        case .day: calendar.component(.day, from: date)
        case .month: calendar.component(.month, from: date)
        case .year: calendar.component(.year, from: date)
        case .era: calendar.component(.era, from: date)
        case .hour: calendar.component(.hour, from: date) % hoursPerCycle
        case .minute: calendar.component(.minute, from: date)
        case .second: calendar.component(.second, from: date)
        case .dayPeriod: calendar.component(.hour, from: date) / ClockFace.hourCount
        case .weekday: calendar.component(.weekday, from: date)
        }
    }

    /// Whether the hour segment is a twelve-hour clock that counts from 0, the `K` symbol.
    var countsHoursFromZero: Bool {
        segments.first { $0.field == .hour }?.symbol?.first == "K"
    }

    var hoursPerCycle: Int {
        usesTwelveHourClock ? ClockFace.hourCount : calendar.maximumRange(of: .hour)?.count ?? ClockFace.hourCount * 2
    }

    /// The values a field wraps through, or `nil` for the year, which does not wrap.
    func cycle(of field: Field) -> Range<Int>? {
        switch field {
        case .day: calendar.range(of: .day, in: .month, for: date)
        case .month: calendar.range(of: .month, in: .year, for: date)
        case .year, .weekday: nil
        case .era: calendar.maximumRange(of: .era)
        case .hour: 0..<hoursPerCycle
        case .minute: calendar.maximumRange(of: .minute)
        case .second: calendar.maximumRange(of: .second)
        case .dayPeriod: Self.dayPeriods
        }
    }

    /// The date with one field set to a value, or `nil` when that value does not exist there.
    func replacing(_ field: Field, with value: Int) -> Date? {
        let units: Set<Calendar.Component> = [.era, .year, .month, .day, .hour, .minute, .second, .nanosecond]
        var parts = calendar.dateComponents(units, from: date)
        let hour = parts.hour ?? 0
        switch field {
        case .day: parts.day = value
        case .month: parts.month = value
        case .year: parts.year = value
        case .era: parts.era = value
        case .hour: parts.hour = hour - hour % hoursPerCycle + value
        case .minute: parts.minute = value
        case .second: parts.second = value
        case .dayPeriod: parts.hour = hour % ClockFace.hourCount + value * ClockFace.hourCount
        // A weekday is not set by its number: a step moves the day.
        case .weekday: break
        }
        if [.month, .year, .era].contains(field), let day = parts.day {
            parts.day = 1
            guard let first = calendar.date(from: parts), let days = calendar.range(of: .day, in: .month, for: first)
            else { return nil }
            parts.day = min(day, days.upperBound - 1)
        }
        guard let result = date(keepingOccurrence: parts) else { return nil }
        // Foundation moves a value that does not exist to a neighbour; reading the date back
        // tells the two apart.
        let unit = Self.unit(of: field)
        return calendar.component(unit, from: result) == parts.value(for: unit) ? result : nil
    }

    private static let wallClockUnits: Set<Calendar.Component> = [
        .era, .year, .month, .day, .hour, .minute, .second, .nanosecond,
    ]

    /// The date of the components in the same occurrence of a repeated wall-clock time as the
    /// field's date. Foundation gives the first occurrence, so in the hour that an autumn change
    /// repeats, an edit of the second 01:30 would move the date back by an hour.
    private func date(keepingOccurrence parts: DateComponents) -> Date? {
        guard let first = calendar.date(from: parts) else { return nil }
        guard let own = calendar.date(from: calendar.dateComponents(Self.wallClockUnits, from: date)) else {
            return first
        }
        let shift = date.timeIntervalSince(own).rounded()
        guard shift > 0 else { return first }
        let later = first.addingTimeInterval(shift)
        let shown = Self.wallClockUnits.subtracting([.nanosecond])
        return calendar.dateComponents(shown, from: later) == calendar.dateComponents(shown, from: first)
            ? later : first
    }

    private static func unit(of field: Field) -> Calendar.Component {
        switch field {
        case .day, .weekday: .day
        case .month: .month
        case .year: .year
        case .era: .era
        case .hour, .dayPeriod: .hour
        case .minute: .minute
        case .second: .second
        }
    }
}

/// The digits of a segment's text, in whatever script the locale writes them.
enum DateFieldDigits {
    static let base = 10

    /// The value of each character of a text, or `nil` when one of them is not a digit.
    static func values(of text: String) -> [Int]? {
        let values = text.compactMap { character in character.wholeNumberValue.flatMap { $0 < base ? $0 : nil } }
        return values.count == text.count ? values : nil
    }

    /// The text of a value with `count` digits, in the script of the digits of `sample`. The
    /// digits of a script follow each other in Unicode, so the script's zero gives the other nine.
    static func text(of value: Int, count: Int, like sample: String) -> String {
        let zero = zero(of: sample)
        var digits: [Character] = []
        var rest = value
        for _ in 0..<count {
            digits.append(Unicode.Scalar(zero + UInt32(rest % base)).map(Character.init) ?? "0")
            rest /= base
        }
        return String(digits.reversed())
    }

    /// One text per digit, each as long as `sample` and at least `fewest` digits, or the sample
    /// alone when it is not written in digits.
    static func everyDigit(filling sample: String, fewest: Int) -> Set<String> {
        guard values(of: sample) != nil else { return [sample] }
        let count = max(sample.count, fewest)
        return Set((0..<base).map { digit in String(repeating: text(of: digit, count: 1, like: sample), count: count) })
    }

    private static func zero(of sample: String) -> UInt32 {
        let latin = ("0" as Unicode.Scalar).value
        for character in sample {
            guard let value = character.wholeNumberValue, value < base, character.unicodeScalars.count == 1,
                let scalar = character.unicodeScalars.first
            else { continue }
            return scalar.value - UInt32(value)
        }
        return latin
    }
}

/// Keeps the texts each part can show, by calendar and format, for every field of the process.
/// Formatting them is most of the time a control in a text style takes to be made: about 200
/// dates and a formatter for each part, 2 ms of 3 on a Mac of 2020. A second control with the
/// same calendar and format formats nothing
/// ([#146](https://github.com/martonpaulo/MacDatePicker/issues/146)).
final class PossibleTexts: @unchecked Sendable {
    /// The calendar holds its locale and its time zone; the symbol is the part's format.
    struct Key: Hashable {
        let calendar: Calendar
        let symbol: String
        let field: DateFieldSegments.Field
    }

    static let shared = PossibleTexts()
    /// More calendars and formats than an app shows at once; past it the cache starts again.
    private static let limit = 64

    private let lock = NSLock()
    private var kept: [Key: Set<String>] = [:]

    func texts(for key: Key, make: () -> Set<String>) -> Set<String> {
        lock.lock()
        defer { lock.unlock() }
        if let texts = kept[key] { return texts }
        if kept.count >= Self.limit { kept.removeAll(keepingCapacity: true) }
        let texts = make()
        kept[key] = texts
        return texts
    }
}
