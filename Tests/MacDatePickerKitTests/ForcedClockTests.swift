import Foundation
import Testing

@testable import MacDatePickerKit

/// The 12-hour or 24-hour clock that the person's system setting forces on every locale, as the
/// native control shows a locale that an app sets
/// ([#32](https://github.com/martonpaulo/MacDatePicker/issues/32)). Each test gives the setting as
/// a value, so it reads the same on every Mac. The instant is 8 December 2026, 14:30 UTC.
@Suite struct ForcedClockTests {
    private typealias Clock = DateFieldFormat.HourCycle

    private static let afternoon = Fixtures.date(2026, 12, 8, 14, 30)

    private static func field(_ locale: String, forced: Clock?, format: DateFieldFormat = .native) -> DateFieldSegments
    {
        DateFieldSegments(
            date: afternoon, elements: .hourMinute, calendar: Fixtures.calendar(),
            locale: Locale(identifier: locale).following(forcedClock: forced), timeZone: .gmt, format: format)
    }

    private static func face(_ locale: String, forced: Clock?) -> ClockFace {
        ClockFace(
            date: afternoon, showsSeconds: false, calendar: Fixtures.calendar(),
            locale: Locale(identifier: locale).following(forcedClock: forced), timeZone: .gmt)
    }

    private static func text(_ field: DateFieldSegments) -> String { field.segments.map(\.text).joined() }

    @Test(arguments: [("ja_JP", "午後"), ("pt_BR", "PM"), ("de_DE@hours=h23", "PM")])
    func theForcedTwelveHourClockReachesTheFieldAndTheClockOfEveryLocale(locale: String, word: String) {
        let field = Self.field(locale, forced: .twelveHour)

        #expect(field.usesTwelveHourClock && field.fields.contains(.dayPeriod))
        #expect(Self.text(field).contains(word) && Self.text(field).contains("2:30"))
        #expect(Self.face(locale, forced: .twelveHour).dayPeriodSymbol == word)
    }

    /// The field keeps the clock of the locale; the clock face shows its word always
    /// ([#36](https://github.com/martonpaulo/MacDatePicker/issues/36)).
    @Test(arguments: [("ja_JP", "午後"), ("pt_BR", "PM"), ("de_DE@hours=h23", "PM")])
    func withNothingForcedALocaleKeepsItsOwnClock(locale: String, word: String) {
        let field = Self.field(locale, forced: nil)

        #expect(Locale(identifier: locale).following(forcedClock: nil) == Locale(identifier: locale))
        #expect(!field.usesTwelveHourClock && !field.fields.contains(.dayPeriod))
        #expect(Self.text(field) == "14:30")
        #expect(Self.face(locale, forced: nil).dayPeriodSymbol == word)
    }

    @Test(arguments: [("en_US", "PM"), ("ja_JP@hours=h12", "午後"), ("ko_KR", "오후")])
    func theForcedTwentyFourHourClockReachesTheFieldOfEveryLocale(locale: String, word: String) {
        let field = Self.field(locale, forced: .twentyFourHour)

        #expect(!Self.field(locale, forced: nil).fields.isEmpty && Self.field(locale, forced: nil).usesTwelveHourClock)
        #expect(!field.usesTwelveHourClock && !field.fields.contains(.dayPeriod))
        #expect(Self.text(field) == "14:30")
        #expect(Self.face(locale, forced: .twentyFourHour).dayPeriodSymbol == word)
    }

    @Test func theHourCycleOfTheFormatWinsOverTheForcedClock() {
        let military = Self.field("ja_JP", forced: .twelveHour, format: DateFieldFormat(hourCycle: .twentyFourHour))
        let civil = Self.field("en_US", forced: .twentyFourHour, format: DateFieldFormat(hourCycle: .twelveHour))

        #expect(!military.usesTwelveHourClock && Self.text(military) == "14:30")
        #expect(civil.usesTwelveHourClock && civil.fields.contains(.dayPeriod))
    }

    @Test func theSettingForcesAClockOnlyWithABooleanAndTwentyFourHoursWin() {
        #expect(Clock.forced(twelveHour: nil, twentyFourHour: nil) == nil)
        #expect(Clock.forced(twelveHour: false, twentyFourHour: false) == nil)
        #expect(Clock.forced(twelveHour: true, twentyFourHour: nil) == .twelveHour)
        #expect(Clock.forced(twelveHour: nil, twentyFourHour: true) == .twentyFourHour)
        #expect(Clock.forced(twelveHour: true, twentyFourHour: true) == .twentyFourHour)
        // The native control takes no text for the setting, measured with a process argument.
        #expect(Clock.forced(twelveHour: "YES", twentyFourHour: "YES") == nil)
    }

    /// The seam of the rule above: the formatter's locale is built again from the locale's
    /// components and the calendar, so the person's own preferences, which `Locale.current`
    /// carries on a Mac, never reach the pattern. Taking the locale as it is fails here
    /// ([#63](https://github.com/martonpaulo/MacDatePicker/issues/63)).
    @Test(arguments: [Locale.current, Locale(identifier: "en_US"), Locale(identifier: "ja_JP@hours=h12")])
    func theFormattersLocaleIsBuiltAgainFromTheLocalesComponents(locale: Locale) {
        let calendar = Fixtures.calendar()
        var components = Locale.Components(locale: locale)
        components.calendar = calendar.identifier

        #expect(DateFormatter.picker(calendar: calendar, locale: locale).locale == Locale(components: components))
        #expect(DateFormatter.picker(calendar: calendar, locale: locale).locale.calendar.identifier == .gregorian)
    }
}
