import Foundation
import Testing

@testable import MacDatePickerKit

@Suite struct DateFieldEditingTests {
    private static func editing(
        _ date: Date,
        _ elements: DatePickerElements,
        locale: String = "en_US"
    ) -> DateFieldEditing {
        DateFieldEditing(
            DateFieldSegments(
                date: date, elements: elements, calendar: Fixtures.calendar(), locale: Locale(identifier: locale),
                timeZone: .gmt))
    }

    private let afternoon = Fixtures.date(2026, 12, 8, 14, 30)

    /// Types each character in turn into one segment, as a person does.
    private static func type(
        _ text: String,
        into field: DateFieldSegments.Field,
        from date: Date,
        _ elements: DatePickerElements,
        locale: String = "en_US"
    ) -> DateFieldEditing.Typed? {
        var typed: DateFieldEditing.Typed?
        for character in text {
            let current = typed?.date ?? date
            typed = editing(current, elements, locale: locale).typing(character, into: field, after: typed?.entry)
        }
        return typed
    }

    // MARK: - Stepping

    @Test func steppingTheMinuteFollowsTheIntervalAndKeepsTheHour() {
        let editing = Self.editing(Fixtures.date(2026, 12, 8, 14, 57), .hourMinute)

        #expect(editing.stepped(.minute, .up, interval: MinuteInterval(15)) == Fixtures.date(2026, 12, 8, 14, 0))
        #expect(editing.stepped(.minute, .down, interval: MinuteInterval(15)) == Fixtures.date(2026, 12, 8, 14, 45))
    }

    @Test func steppingWithTheDefaultIntervalIsTheNativeStep() {
        let editing = Self.editing(afternoon, [.yearMonthDay, .hourMinute])

        #expect(editing.stepped(.minute, .up) == Fixtures.date(2026, 12, 8, 14, 31))
        #expect(editing.stepped(.day, .down) == Fixtures.date(2026, 12, 7, 14, 30))
    }

    @Test func steppingTheMinuteSkipsMinutesOutsideTheAllowedDates() {
        let allowed = Fixtures.date(2026, 12, 8, 14, 20)...Fixtures.date(2026, 12, 8, 14, 50)
        let editing = Self.editing(Fixtures.date(2026, 12, 8, 14, 45), .hourMinute)

        #expect(
            editing.stepped(.minute, .up, interval: MinuteInterval(15), allowed: allowed)
                == Fixtures.date(2026, 12, 8, 14, 30))
    }

    // MARK: - Typing

    @Test func twoDigitsFillTheMonthAndTheFocusMovesOn() {
        let first = Self.type("1", into: .month, from: afternoon, .yearMonthDay)
        let both = Self.type("11", into: .month, from: afternoon, .yearMonthDay)

        #expect(first?.date == Fixtures.date(2026, 1, 8, 14, 30))
        #expect(first?.entry == DateFieldEditing.Entry(field: .month, value: 1, count: 1))
        #expect(both?.date == Fixtures.date(2026, 11, 8, 14, 30))
        #expect(both?.entry == nil)
    }

    @Test func aDigitThatCannotBeFollowedFillsTheSegmentAtOnce() {
        let typed = Self.type("4", into: .day, from: afternoon, .yearMonthDay)

        #expect(typed?.date == Fixtures.date(2026, 12, 4, 14, 30))
        #expect(typed?.entry == nil)
    }

    @Test func aTypedValueIsClampedToItsSegment() {
        let february = Fixtures.date(2027, 2, 10)

        #expect(
            Self.type("13", into: .month, from: afternoon, .yearMonthDay)?.date == Fixtures.date(2026, 12, 8, 14, 30))
        #expect(Self.type("29", into: .day, from: february, .yearMonthDay)?.date == Fixtures.date(2027, 2, 28))
        #expect(
            Self.type("25", into: .hour, from: afternoon, .hourMinute, locale: "de_DE")?.date
                == Fixtures.date(2026, 12, 8, 23, 30))
    }

    @Test func aLeadingZeroWaitsForTheNextDigit() {
        let zero = Self.type("0", into: .day, from: afternoon, .yearMonthDay)

        #expect(zero?.date == afternoon)
        #expect(Self.type("05", into: .day, from: afternoon, .yearMonthDay)?.date == Fixtures.date(2026, 12, 5, 14, 30))
    }

    @Test func aTwelveHourFieldKeepsTheHalfOfTheDay() {
        #expect(Self.type("9", into: .hour, from: afternoon, .hourMinute)?.date == Fixtures.date(2026, 12, 8, 21, 30))
        #expect(Self.type("12", into: .hour, from: afternoon, .hourMinute)?.date == Fixtures.date(2026, 12, 8, 12, 30))
        #expect(
            Self.type("12", into: .hour, from: Fixtures.date(2026, 12, 8, 9), .hourMinute)?.date
                == Fixtures.date(2026, 12, 8, 0))
    }

    @Test func aTwentyFourHourFieldTakesTheWholeDay() {
        #expect(
            Self.type("21", into: .hour, from: afternoon, .hourMinute, locale: "de_DE")?.date
                == Fixtures.date(2026, 12, 8, 21, 30))
    }

    @Test func aYearTakesFourDigits() {
        let typed = Self.type("2031", into: .year, from: afternoon, .yearMonthDay)

        #expect(typed?.date == Fixtures.date(2031, 12, 8, 14, 30))
        #expect(typed?.entry == nil)
        #expect(Self.type("203", into: .year, from: afternoon, .yearMonthDay)?.entry?.count == 3)
    }

    @Test func arabicIndicDigitsAreDigits() {
        #expect(
            Self.type("٢٥", into: .day, from: afternoon, .yearMonthDay)?.date == Fixtures.date(2026, 12, 25, 14, 30))
    }

    @Test func aLetterOrASegmentWithoutDigitsTypesNothing() {
        let editing = Self.editing(afternoon, [.yearMonthDay, .hourMinute])

        #expect(editing.typing("x", into: .day) == nil)
        #expect(editing.typing("1", into: .dayPeriod) == nil)
    }

    @Test func aTypedDateIsKeptInsideTheAllowedDates() {
        let allowed = Fixtures.date(2026, 12, 5)...Fixtures.date(2026, 12, 20)
        let typed = Self.editing(afternoon, .yearMonthDay).typing("9", into: .month, allowed: allowed)

        #expect(typed?.date == allowed.lowerBound)
    }

    // MARK: - Moving

    @Test func arrowsMoveBetweenSegmentsAndWrapAtTheEnds() {
        let editing = Self.editing(afternoon, .yearMonthDay)

        #expect(editing.field(from: nil, .right) == .month)
        #expect(editing.field(from: .month, .right) == .day)
        #expect(editing.field(from: .year, .right) == .month)
        #expect(editing.field(from: .month, .left) == .year)
    }

    @Test func arrowsAreMirroredInARightToLeftField() {
        // Arabic reads day, month, year from the right.
        let editing = Self.editing(afternoon, .yearMonthDay, locale: "ar_EG")

        #expect(editing.field(from: nil, .left) == .day)
        #expect(editing.field(from: .day, .left) == .month)
        #expect(editing.field(from: .month, .right) == .day)
    }

    @Test func tabLeavesTheFieldAfterItsLastSegment() {
        let editing = Self.editing(afternoon, .yearMonthDay)

        #expect(editing.field(after: nil) == .month)
        #expect(editing.field(after: .day) == .year)
        #expect(editing.field(after: .year) == nil)
        #expect(editing.field(before: .month) == nil)
        #expect(editing.field(before: nil) == .year)
    }
}
