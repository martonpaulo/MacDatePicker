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

/// The text styles' field for one date: its segments in the locale's order, and the date that
/// stepping one segment up or down gives.
///
/// The pattern comes from Foundation for the elements, the calendar and the locale, so the order,
/// the separators and the digits are the locale's own. The segments are in reading order; for a
/// right-to-left locale the view lays them out from the right.
package struct DateFieldSegments: Equatable, Sendable {
    /// What an editable segment changes.
    package enum Field: Equatable, Sendable, CaseIterable {
        case day
        case month
        case year
        case era
        case hour
        case minute
        case second
        case dayPeriod
    }

    /// One run of the field's text. A segment without a field is a separator.
    package struct Segment: Equatable, Sendable {
        package let field: Field?
        package let text: String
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
    private let date: Date
    private let calendar: Calendar

    /// The editable fields, in the order the field shows them.
    package var fields: [Field] { segments.compactMap(\.field) }

    package init(date: Date, elements: DatePickerElements, calendar: Calendar, locale: Locale, timeZone: TimeZone) {
        var calendar = calendar
        calendar.locale = locale
        calendar.timeZone = timeZone
        self.date = date
        self.calendar = calendar
        isRightToLeft = locale.language.characterDirection == .rightToLeft

        let formatter = DateFormatter.picker(calendar: calendar, locale: locale)
        let template = Self.template(for: elements)
        if template.isEmpty {
            segments = []
            usesTwelveHourClock = false
            return
        }
        formatter.setLocalizedDateFormatFromTemplate(template)
        let pattern = formatter.dateFormat ?? ""
        usesTwelveHourClock = DateFormatter.usesTwelveHourClock(pattern)
        segments = DatePatternToken.tokens(of: pattern).map { token in
            switch token {
            case .literal(let text):
                return Segment(field: nil, text: text)
            case .symbol(let symbol):
                formatter.dateFormat = symbol
                return Segment(field: symbol.first.flatMap { Self.fields[$0] }, text: formatter.string(from: date))
            }
        }
    }

    /// The date with one field moved a step up or down.
    ///
    /// A field wraps around inside its cycle, as in the native field: the day inside its month, the
    /// month inside its year, the hour inside the day or the half day, the minute and the second
    /// inside their hour and minute, the AM/PM symbol between its two values. It skips each value
    /// that does not exist (a month of a common Hebrew year, an hour that daylight saving skips) or
    /// that lies outside the allowed dates, and keeps the date when no other value is allowed. The
    /// year has no cycle: it moves by one and is then clamped to the allowed dates. A day that the
    /// new month or year lacks becomes that month's last day.
    package func stepped(_ field: Field, _ step: Step, allowed: ClosedRange<Date>? = nil) -> Date {
        let current = value(of: field)
        guard let cycle = cycle(of: field) else {
            let moved = replacing(field, with: current + step.rawValue) ?? date
            return SelectionRules.clamp(moved, to: allowed)
        }
        for distance in 1..<max(cycle.count, 1) {
            let offset = current - cycle.lowerBound + distance * step.rawValue
            let wrapped = cycle.lowerBound + ((offset % cycle.count) + cycle.count) % cycle.count
            if let candidate = replacing(field, with: wrapped), allowed?.contains(candidate) ?? true {
                return candidate
            }
        }
        return date
    }

    // MARK: - Pattern

    /// The date format symbols of each field, from the Unicode date field symbol table.
    private static let fields: [Character: Field] = [
        "G": .era,
        "y": .year, "Y": .year, "u": .year, "U": .year, "r": .year,
        "M": .month, "L": .month,
        "d": .day,
        "h": .hour, "H": .hour, "k": .hour, "K": .hour,
        "m": .minute,
        "s": .second,
        "a": .dayPeriod, "b": .dayPeriod, "B": .dayPeriod,
    ]

    private static func template(for elements: DatePickerElements) -> String {
        var template = elements.contains(.era) ? "G" : ""
        if elements.contains(.yearMonthDay) {
            template += "yMd"
        } else if elements.contains(.yearMonth) {
            template += "yM"
        }
        if elements.contains(.hourMinuteSecond) {
            template += "jmmss"
        } else if elements.contains(.hourMinute) {
            template += "jmm"
        }
        return template
    }

    // MARK: - Stepping

    private static let dayPeriods = 0..<2

    private func value(of field: Field) -> Int {
        switch field {
        case .day: calendar.component(.day, from: date)
        case .month: calendar.component(.month, from: date)
        case .year: calendar.component(.year, from: date)
        case .era: calendar.component(.era, from: date)
        case .hour: calendar.component(.hour, from: date) % hoursPerCycle
        case .minute: calendar.component(.minute, from: date)
        case .second: calendar.component(.second, from: date)
        case .dayPeriod: calendar.component(.hour, from: date) / ClockFace.hourCount
        }
    }

    private var hoursPerCycle: Int {
        usesTwelveHourClock ? ClockFace.hourCount : calendar.maximumRange(of: .hour)?.count ?? ClockFace.hourCount * 2
    }

    /// The values a field wraps through, or `nil` for the year, which does not wrap.
    private func cycle(of field: Field) -> Range<Int>? {
        switch field {
        case .day: calendar.range(of: .day, in: .month, for: date)
        case .month: calendar.range(of: .month, in: .year, for: date)
        case .year: nil
        case .era: calendar.maximumRange(of: .era)
        case .hour: 0..<hoursPerCycle
        case .minute: calendar.maximumRange(of: .minute)
        case .second: calendar.maximumRange(of: .second)
        case .dayPeriod: Self.dayPeriods
        }
    }

    /// The date with one field set to a value, or `nil` when that value does not exist there.
    private func replacing(_ field: Field, with value: Int) -> Date? {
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
        }
        if [.month, .year, .era].contains(field), let day = parts.day {
            parts.day = 1
            guard let first = calendar.date(from: parts), let days = calendar.range(of: .day, in: .month, for: first)
            else { return nil }
            parts.day = min(day, days.upperBound - 1)
        }
        guard let result = calendar.date(from: parts) else { return nil }
        // Foundation moves a value that does not exist to a neighbour; reading the date back
        // tells the two apart.
        let unit = Self.unit(of: field)
        return calendar.component(unit, from: result) == parts.value(for: unit) ? result : nil
    }

    private static func unit(of field: Field) -> Calendar.Component {
        switch field {
        case .day: .day
        case .month: .month
        case .year: .year
        case .era: .era
        case .hour, .dayPeriod: .hour
        case .minute: .minute
        case .second: .second
        }
    }
}
