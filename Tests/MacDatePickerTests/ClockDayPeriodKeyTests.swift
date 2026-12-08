import AppKit
import Testing

@testable import MacDatePicker

/// The first letter of the AM or PM symbol sets that half of the day on a focused clock, as the
/// iOS time control takes `a` and `p` (#92). Each key goes through `NSWindow.sendEvent`.
@Suite struct ClockDayPeriodKeyTests {
    private typealias Harness = FieldHarness

    /// A clock alone at 13:45:20, focused in a window.
    private static func clock(locale: String = "en_US") -> (Harness, NSWindow) {
        let harness = Harness(.hourMinuteSecond, locale: locale)
        harness.control.datePickerStyle = .clockAndCalendar
        harness.start(at: Harness.date(2026, 12, 17, 13, 45))
        let window = Offscreen.window(holding: harness.control)
        window.makeFirstResponder(harness.control)
        return (harness, window)
    }

    private static func letter(_ character: String) throws -> NSEvent {
        try Keys.down((characters: character, code: 0))
    }

    @Test func theLetterOfAHalfOfTheDaySetsItWithOneAction() throws {
        let (harness, window) = Self.clock()
        #expect(window.firstResponder === harness.control.graphical.clockView)

        window.sendEvent(try Self.letter("a"))
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 1, 45) && harness.receiver.actions == 1)
        window.sendEvent(try Self.letter("p"))
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 13, 45) && harness.receiver.actions == 2)
        window.sendEvent(try Self.letter("A"))
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 1, 45) && harness.receiver.actions == 3)
        window.sendEvent(try Self.letter("P"))
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 13, 45) && harness.receiver.actions == 4)
    }

    @Test func theLetterOfTheHalfAlreadySetChangesNothing() throws {
        let (harness, window) = Self.clock()

        window.sendEvent(try Self.letter("p"))
        window.sendEvent(try Self.letter("x"))

        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 13, 45) && harness.receiver.actions == 0)
    }

    /// The letters come from the locale's own symbols.
    @Test func aLocaleWithOtherSymbolsUsesItsOwnLetters() throws {
        let (harness, window) = Self.clock(locale: "el_GR")
        var calendar = harness.calendar
        calendar.locale = Locale(identifier: "el_GR")
        let morning = try #require(calendar.amSymbol.first)

        window.sendEvent(try Self.letter("a"))
        #expect(harness.receiver.actions == 0)
        window.sendEvent(try Self.letter(String(morning)))
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 1, 45) && harness.receiver.actions == 1)
    }
}
