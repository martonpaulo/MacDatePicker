import Foundation
import Testing

@testable import MacDatePickerKit

@Suite struct ClockFaceTests {
    private static func face(
        _ date: Date,
        showsSeconds: Bool = true,
        locale: String = "en_US",
        timeZone: TimeZone = .gmt
    ) -> ClockFace {
        ClockFace(
            date: date,
            showsSeconds: showsSeconds,
            calendar: Fixtures.calendar(),
            locale: Locale(identifier: locale),
            timeZone: timeZone
        )
    }

    private static func isClose(_ angle: Double?, _ expected: Double) -> Bool {
        guard let angle else { return false }
        return abs(angle - expected) < 1e-9
    }

    @Test func midnightPointsEveryHandAtTwelve() {
        let face = Self.face(Fixtures.date(2026, 12, 8))

        #expect(face.hourAngle == 0)
        #expect(face.minuteAngle == 0)
        #expect(face.secondAngle == 0)
        #expect(face.dayPeriodSymbol == "AM")
        #expect(face.hourNumerals == ["12", "1", "2", "3", "4", "5", "6", "7", "8", "9", "10", "11"])
    }

    @Test func theLastSecondOfTheDayPointsJustBeforeTwelve() {
        let face = Self.face(Fixtures.date(2026, 12, 8, 23, 59, 59))
        let hours: Double = 11 + 59.0 / 60 + 59.0 / 3600
        let minutes: Double = 59 + 59.0 / 60

        #expect(Self.isClose(face.hourAngle, hours * 30))
        #expect(Self.isClose(face.minuteAngle, minutes * 6))
        #expect(Self.isClose(face.secondAngle, 354))
        #expect(face.dayPeriodSymbol == "PM")
    }

    @Test func aClockWithoutSecondsHasNoSecondHand() {
        let face = Self.face(Fixtures.date(2026, 12, 8, 14, 30, 15), showsSeconds: false)

        #expect(face.secondAngle == nil)
        #expect(Self.isClose(face.minuteAngle, 30.25 * 6))
    }

    /// The face has twelve hours, so the native clock shows the word with a 24-hour clock too
    /// ([#36](https://github.com/martonpaulo/MacDatePicker/issues/36)).
    @Test func aTwentyFourHourLocaleKeepsItsDayPeriodSymbol() {
        let date = Fixtures.date(2026, 12, 8, 14, 30)

        #expect(Self.face(date, locale: "de_DE").dayPeriodSymbol == "PM")
        #expect(Self.face(date, locale: "ja_JP").dayPeriodSymbol == "午後")
        #expect(Self.face(date, locale: "ko_KR").dayPeriodSymbol == "오후")
        #expect(Self.face(Fixtures.date(2026, 12, 8, 2, 30), locale: "ja_JP").dayPeriodSymbol == "午前")
    }

    @Test func aTimeZoneThatMovesTheDayMovesTheHands() {
        // 20:00 in UTC on 8 December is 05:00 on 9 December in Tokyo.
        let date = Fixtures.date(2026, 12, 8, 20)
        let utc = Self.face(date)
        let tokyo = Self.face(date, timeZone: Fixtures.tokyo)

        #expect(utc.hourAngle == 240)
        #expect(utc.dayPeriodSymbol == "PM")
        #expect(tokyo.hourAngle == 150)
        #expect(tokyo.dayPeriodSymbol == "AM")
    }

    @Test func theDaylightSavingChangeSkipsTheHourItRemoves() {
        // On 14 March 2027 New York moves from 02:00 to 03:00, so 03:30 is 07:30 in UTC, and the
        // instant an hour earlier reads 01:30.
        let halfPastThree = Fixtures.date(2027, 3, 14, 3, 30, in: Fixtures.newYork)
        let face = Self.face(halfPastThree, timeZone: Fixtures.newYork)
        let hourEarlier = Self.face(halfPastThree.addingTimeInterval(-3600), timeZone: Fixtures.newYork)

        #expect(halfPastThree == Fixtures.date(2027, 3, 14, 7, 30))
        #expect(face.hourAngle == 105)
        #expect(face.minuteAngle == 180)
        #expect(hourEarlier.hourAngle == 45)
    }

    @Test func persianDigitsNumberTheHours() {
        let face = Self.face(Fixtures.date(2026, 12, 8), locale: "fa_IR")

        #expect(face.hourNumerals.prefix(3) == ["۱۲", "۱", "۲"])
        // Persian in Iran uses a 24-hour clock, and the face still has its word.
        #expect(!face.dayPeriodSymbol.isEmpty)
    }

    @Test func devanagariDigitsNumberTheHours() {
        let face = Self.face(Fixtures.date(2026, 12, 8), locale: "hi_IN@numbers=deva")

        #expect(face.hourNumerals.prefix(3) == ["१२", "१", "२"])
        #expect(face.hourNumerals.last == "११")
    }
}
