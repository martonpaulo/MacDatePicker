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
        DatePatternToken.tokens(of: pattern).contains { token in
            guard case .symbol(let symbol) = token, let letter = symbol.first else { return false }
            return twelveHourSymbols.contains(letter)
        }
    }

    private static let twelveHourSymbols: Set<Character> = ["h", "K"]
}

/// One run of a date format pattern: a field symbol such as `yyyy`, or literal text.
enum DatePatternToken: Equatable {
    case symbol(String)
    case literal(String)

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
