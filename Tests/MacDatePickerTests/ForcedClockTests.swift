import AppKit
import MacDatePickerKit
import Testing

@testable import MacDatePicker

/// The control shows the clock that the person's system setting forces in every locale an app
/// gives it, as the native control ([#32](https://github.com/martonpaulo/MacDatePicker/issues/32)).
/// Each test gives the setting to the control, so it reads the same on every Mac. The instant is
/// 17 December 2026, 15:30:20 UTC.
@Suite struct ForcedClockTests {
    private typealias Harness = FieldHarness

    private static func clock(_ locale: String, forced: DateFieldFormat.HourCycle?) -> ClockView {
        let control = MacDatePickerControl(frame: .zero)
        control.datePickerStyle = .clockAndCalendar
        control.datePickerElements = .hourMinute
        control.timeZone = .gmt
        control.locale = Locale(identifier: locale)
        control.dateValue = Harness.date(2026, 12, 17)
        control.forcedClock = forced
        return control.graphical.clockView
    }

    @Test(arguments: [("ja_JP", "午後"), ("pt_BR", "PM")])
    func theForcedTwelveHourClockReachesTheFieldAndTheClock(locale: String, word: String) {
        let harness = Harness(.hourMinute, locale: locale, forcedClock: .twelveHour)

        #expect(harness.text(of: .dayPeriod) == word && harness.text(of: .hour) == "3")
        #expect(harness.field.segments.possibleTexts(of: .hour).count == 12)
        #expect(Self.clock(locale, forced: .twelveHour).face.dayPeriodSymbol == word)
    }

    @Test(arguments: ["ja_JP", "pt_BR"])
    func withNothingForcedTheLocaleKeepsItsTwentyFourHourClock(locale: String) {
        let harness = Harness(.hourMinute, locale: locale)

        #expect(harness.text == "15:30")
        #expect(Self.clock(locale, forced: nil).face.dayPeriodSymbol == nil)
    }

    @Test func theForcedTwentyFourHourClockReachesATwelveHourLocale() {
        let harness = Harness(.hourMinute, forcedClock: .twentyFourHour)

        #expect(harness.text == "15:30")
        #expect(Self.clock("en_US", forced: .twentyFourHour).face.dayPeriodSymbol == nil)
    }

    @Test func aChangeOfTheForcedClockRedrawsTheFieldAtItsNewSize() {
        let harness = Harness(.hourMinute, locale: "ja_JP")
        let narrow = harness.control.intrinsicContentSize

        harness.control.forcedClock = .twelveHour

        #expect(harness.text(of: .dayPeriod) == "午後")
        #expect(harness.control.intrinsicContentSize.width > narrow.width)
    }

    @Test func theHourCycleOfTheFieldFormatWinsOverTheForcedClock() {
        let harness = Harness(.hourMinute, locale: "ja_JP", forcedClock: .twelveHour)

        harness.control.fieldFormat = MacDatePickerFieldFormat(hourCycle: .twentyFourHour)

        #expect(harness.text == "15:30")
    }
}
