import MacDatePickerKit

/// How the text styles write a date where an app wants something else than the default layout:
/// the value of `MacDatePickerControl.fieldFormat`.
///
/// Neither the native macOS control nor the iOS controls have it. Every choice is off by default,
/// so `MacDatePickerFieldFormat()` is the default layout. The order of the segments, the separators
/// and every word stay those of the locale.
nonisolated public struct MacDatePickerFieldFormat: Hashable, Sendable {
    /// The clock the hour is written on.
    nonisolated public enum HourCycle: Hashable, Sendable {
        /// Hours from 1 to 12 beside the locale's AM and PM.
        case twelveHour
        /// Hours from 0 to 23.
        case twentyFourHour
    }

    /// How the name of the day is written.
    nonisolated public enum Weekday: Hashable, Sendable {
        /// A short name, such as «Thu».
        case abbreviated
        /// The whole name, such as «Thursday».
        case wide
    }

    /// Whether the day, the month and the hour have two digits, such as «03/09». With `nil`, the
    /// default, the day and the month have two, so every date fills the field, and the hour keeps
    /// what the locale writes. The minutes and the seconds always have two.
    public var leadingZeros: Bool?
    /// The name of the day beside a date that shows its day. `nil`, the default, shows none. The
    /// name is a segment of its own: a step on it moves the day.
    public var weekday: Weekday?
    /// The clock of the hour. `nil`, the default, keeps the locale's and the person's own. A
    /// clock chosen here is what the field shows, whatever the person's system setting for
    /// 24-hour time.
    public var hourCycle: HourCycle?
    /// Whether the date is the year alone. Off by default. For a month and a year, set the native
    /// `datePickerElements` to `.yearMonth` instead.
    public var showsYearAlone: Bool

    /// A format with the choices given. Without any it is the default layout.
    public init(
        leadingZeros: Bool? = nil, weekday: Weekday? = nil, hourCycle: HourCycle? = nil, showsYearAlone: Bool = false
    ) {
        self.leadingZeros = leadingZeros
        self.weekday = weekday
        self.hourCycle = hourCycle
        self.showsYearAlone = showsYearAlone
    }

    /// The format as the date rules take it.
    var rules: DateFieldFormat {
        var rules = DateFieldFormat(leadingZeros: leadingZeros, showsYearAlone: showsYearAlone)
        switch weekday {
        case .abbreviated?: rules.weekday = .abbreviated
        case .wide?: rules.weekday = .wide
        case nil: break
        }
        switch hourCycle {
        case .twelveHour?: rules.hourCycle = .twelveHour
        case .twentyFourHour?: rules.hourCycle = .twentyFourHour
        case nil: break
        }
        return rules
    }
}
