import Foundation

extension DateFormatter {
    /// A formatter whose locale names the calendar, so its patterns are that calendar's own, and
    /// whose digits are the Hebrew numerals for the Hebrew calendar in Hebrew, as the native control.
    ///
    /// The formatter takes its time zone from the calendar. Every word and digit the date rules
    /// produce comes from a formatter made here.
    static func picker(calendar: Calendar, locale: Locale) -> DateFormatter {
        var components = Locale.Components(locale: locale)
        components.calendar = calendar.identifier
        if calendar.identifier == .hebrew, locale.language.languageCode == .hebrew {
            components.numberingSystem = Locale.NumberingSystem("hebr")
        }
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(components: components)
        formatter.timeZone = calendar.timeZone
        return formatter
    }

    /// Whether a date format pattern writes the hour on a twelve-hour clock (`h` or `K`), which
    /// needs an AM/PM symbol, rather than on a 24-hour clock (`H` or `k`).
    static func usesTwelveHourClock(_ pattern: String) -> Bool {
        DatePatternToken.tokens(of: pattern).contains { $0.isSymbol(in: twelveHourSymbols) }
    }

    private static let twelveHourSymbols = "hK"
}

extension DateFieldFormat.HourCycle {
    /// The clock the person's system setting forces on every locale, or `nil` when the setting
    /// leaves each locale its own.
    package static func forced(by defaults: UserDefaults) -> Self? {
        forced(
            twelveHour: defaults.object(forKey: "AppleICUForce12HourTime"),
            twentyFourHour: defaults.object(forKey: "AppleICUForce24HourTime"))
    }

    /// The clock that the two values of the system setting force. The 24-hour value wins over the
    /// 12-hour one, and a value that is no Boolean forces nothing, as natively.
    static func forced(twelveHour: Any?, twentyFourHour: Any?) -> Self? {
        if twentyFourHour as? Bool == true { return .twentyFourHour }
        if twelveHour as? Bool == true { return .twelveHour }
        return nil
    }
}

extension Locale {
    /// The locale with the clock the person's system setting forces, as the native control shows
    /// a locale that an app sets: the setting wins over the locale's own clock and over its
    /// `hours` keyword. `nil` forces nothing and returns the locale as it is.
    package func following(forcedClock: DateFieldFormat.HourCycle?) -> Locale {
        guard let forcedClock else { return self }
        var components = Locale.Components(locale: self)
        switch forcedClock {
        case .twelveHour: components.hourCycle = .oneToTwelve
        case .twentyFourHour: components.hourCycle = .zeroToTwentyThree
        }
        return Locale(components: components)
    }
}

/// One run of a date format pattern: a field symbol such as `yyyy`, or literal text.
enum DatePatternToken: Equatable {
    case symbol(String)
    case literal(String)

    /// Whether the token is a field whose pattern letter is one of `letters`.
    func isSymbol(in letters: String) -> Bool {
        guard case .symbol(let symbol) = self, let letter = symbol.first else { return false }
        return letters.contains(letter)
    }

    /// Splits a date format pattern into runs of one symbol letter and literal text. Text between
    /// apostrophes is literal, such as `'Uhr'` in German, and two apostrophes stand for one.
    static func tokens(of pattern: String) -> [Self] {
        var tokens: [Self] = []
        var literal = ""
        var quoted = false
        var characters = pattern[...]
        func flush() {
            if !literal.isEmpty { tokens.append(.literal(literal)) }
            literal = ""
        }
        while let character = characters.popFirst() {
            if character == "'" {
                if characters.first == "'" {
                    literal.append(characters.removeFirst())
                } else {
                    quoted.toggle()
                }
            } else if !quoted, character.isASCII, character.isLetter {
                flush()
                var symbol = String(character)
                while characters.first == character { symbol.append(characters.removeFirst()) }
                tokens.append(.symbol(symbol))
            } else {
                literal.append(character)
            }
        }
        flush()
        return tokens
    }
}
