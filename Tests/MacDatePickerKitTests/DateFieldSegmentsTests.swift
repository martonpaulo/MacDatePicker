import Foundation
import Testing

@testable import MacDatePickerKit

@Suite struct DateFieldSegmentsTests {
    private static func field(
        _ date: Date,
        _ elements: DatePickerElements,
        calendar identifier: Calendar.Identifier = .gregorian,
        locale: String = "en_US",
        timeZone: TimeZone = .gmt
    ) -> DateFieldSegments {
        DateFieldSegments(
            date: date,
            elements: elements,
            calendar: Fixtures.calendar(identifier),
            locale: Locale(identifier: locale),
            timeZone: timeZone
        )
    }

    private static func texts(_ field: DateFieldSegments) -> [String] { field.segments.map(\.text) }

    private let afternoon = Fixtures.date(2026, 12, 8, 14, 30, 15)

    // MARK: - Segments

    @Test func anAmericanDateReadsMonthDayYear() {
        let field = Self.field(afternoon, .yearMonthDay)

        #expect(field.fields == [.month, .day, .year])
        #expect(Self.texts(field) == ["12", "/", "08", "/", "2026"])
        #expect(field.isRightToLeft == false)
    }

    @Test func aSegmentWithNoDateShowsADashForEachDigit() {
        let field = Self.field(afternoon, [.yearMonthDay, .hourMinuteSecond])

        #expect(field.placeholder(of: .year) == "----")
        #expect(
            DateFieldSegments.Field.allCases.filter { $0 != .year }.allSatisfy { field.placeholder(of: $0) == "--" })
    }

    @Test func aBritishDateReadsDayMonthYear() {
        let field = Self.field(afternoon, .yearMonthDay, locale: "en_GB")

        #expect(field.fields == [.day, .month, .year])
        #expect(Self.texts(field) == ["08", "/", "12", "/", "2026"])
    }

    @Test func yearAndMonthLeaveOutTheDay() {
        #expect(Self.field(afternoon, .yearMonth).fields == [.month, .year])
    }

    @Test func theEraElementAddsAnEraSegment() {
        let field = Self.field(afternoon, [.yearMonthDay, .era])

        // The American pattern writes the era in its narrow form.
        #expect(field.fields == [.month, .day, .year, .era])
        #expect(field.segments.first { $0.field == .era }?.text == "A")
    }

    @Test func aTwelveHourTimeEndsWithItsDayPeriod() {
        let field = Self.field(afternoon, .hourMinuteSecond)

        #expect(field.fields == [.hour, .minute, .second, .dayPeriod])
        #expect(Self.texts(field) == ["2", ":", "30", ":", "15", "\u{202F}", "PM"])
        #expect(field.usesTwelveHourClock)
    }

    @Test func aTwentyFourHourTimeHasNoDayPeriod() {
        let field = Self.field(afternoon, .hourMinute, locale: "de_DE")

        #expect(field.fields == [.hour, .minute])
        #expect(Self.texts(field) == ["14", ":", "30"])
        #expect(field.usesTwelveHourClock == false)
    }

    @Test func aQuotedLetterIsNotAField() {
        let field = Self.field(afternoon, .hourMinute, locale: "de_DE")
        let clock = Self.field(afternoon, .hourMinute, locale: "fr_CA")

        #expect(field.segments.allSatisfy { $0.field != nil || !$0.text.contains("h") })
        #expect(clock.fields == [.hour, .minute])
        #expect(clock.usesTwelveHourClock == false)
    }

    @Test func aKoreanTimeStartsWithItsDayPeriod() {
        #expect(Self.field(afternoon, .hourMinute, locale: "ko_KR").fields == [.dayPeriod, .hour, .minute])
    }

    @Test func dateAndTimeTogetherKeepTheLocaleOrder() {
        let field = Self.field(afternoon, [.yearMonthDay, .hourMinute])

        #expect(field.fields == [.month, .day, .year, .hour, .minute, .dayPeriod])
    }

    @Test func noElementsMeansNoSegments() {
        #expect(Self.field(afternoon, []).segments.isEmpty)
    }

    @Test func anArabicDateIsRightToLeftWithArabicDigits() {
        let field = Self.field(afternoon, .yearMonthDay, locale: "ar_EG")

        #expect(field.isRightToLeft)
        #expect(field.fields == [.day, .month, .year])
        #expect(field.segments.first?.text == "٠٨")
    }

    @Test func aHebrewDateIsRightToLeft() {
        let field = Self.field(afternoon, .yearMonthDay, locale: "he_IL")

        #expect(field.isRightToLeft)
        #expect(field.fields == [.day, .month, .year])
    }

    /// The separator between the date and the time of a right-to-left field: the comma and the
    /// space are separate runs, so the line draws the comma beside the date, as natively.
    @Test(arguments: ["ar", "ar_EG", "he", "fa"])
    func aRightToLeftSeparatorKeepsItsCommaApartFromItsSpace(locale: String) throws {
        let field = Self.field(afternoon, [.yearMonthDay, .hourMinute], locale: locale)
        let texts = Self.texts(field)
        let comma = try #require(texts.firstIndex { $0.contains("،") || $0.contains(",") })

        #expect(!texts[comma].contains { $0.isWhitespace })
        #expect(texts.indices.contains(comma + 1) && texts[comma + 1].first?.isWhitespace == true)
        #expect(texts.joined() == field.text)
    }

    @Test func aLeftToRightSeparatorStaysOneRun() {
        let field = Self.field(afternoon, [.yearMonthDay, .hourMinute])

        #expect(Self.texts(field).contains(", "))
    }

    @Test func aMarkOfDirectionStaysWithTheTextBeforeIt() {
        #expect(DateFieldSegments.spaceRuns(of: "\u{060C} \u{200E}") == ["\u{060C}", " \u{200E}"])
        #expect(DateFieldSegments.spaceRuns(of: "\u{200F}/") == ["\u{200F}/"])
    }

    @Test func aJapaneseDateStartsWithItsEra() {
        let field = Self.field(afternoon, .yearMonthDay, calendar: .japanese, locale: "ja_JP")

        #expect(field.fields == [.era, .year, .month, .day])
        #expect(Self.texts(field).joined() == "R8/12/08")
    }

    // MARK: - Stepping

    // The expected values are the native field's, observed on macOS 27.2
    // (docs/research/2026-12-native-picker-internals.md, "Keys: stepping a segment").

    @Test func theDayCarriesIntoTheMonthAndTheYear() {
        let last = Self.field(Fixtures.date(2026, 12, 31, 14), .yearMonthDay)
        let first = Self.field(Fixtures.date(2026, 12, 1, 14), .yearMonthDay)
        let february = Self.field(Fixtures.date(2027, 2, 28), .yearMonthDay)

        #expect(last.stepped(.day, .up) == Fixtures.date(2027, 1, 1, 14))
        #expect(first.stepped(.day, .down) == Fixtures.date(2026, 11, 30, 14))
        #expect(february.stepped(.day, .up) == Fixtures.date(2027, 3, 1))
    }

    @Test func theMonthCarriesIntoTheYearAndKeepsAValidDay() {
        let december = Self.field(Fixtures.date(2026, 12, 17), .yearMonthDay)
        let january = Self.field(Fixtures.date(2027, 1, 31), .yearMonthDay)

        #expect(december.stepped(.month, .up) == Fixtures.date(2027, 1, 17))
        #expect(january.stepped(.month, .up) == Fixtures.date(2027, 2, 28))
    }

    @Test func theYearMovesWithoutWrapAndStopsAtTheAllowedDates() {
        let leapDay = Self.field(Fixtures.date(2028, 2, 29), .yearMonthDay)
        let allowed = Fixtures.date(2027, 1, 1)...Fixtures.date(2028, 6, 30)

        #expect(leapDay.stepped(.year, .up) == Fixtures.date(2029, 2, 28))
        #expect(leapDay.stepped(.year, .down) == Fixtures.date(2027, 2, 28))
        #expect(leapDay.stepped(.year, .up, allowed: allowed) == allowed.upperBound)
    }

    @Test func theHourCarriesIntoTheDayAndOnlyTheDayPeriodStaysInside() {
        let morning = Self.field(Fixtures.date(2026, 12, 8, 11, 30), .hourMinute)
        let night = Self.field(Fixtures.date(2026, 12, 8, 23, 30), .hourMinute)

        #expect(morning.stepped(.hour, .up) == Fixtures.date(2026, 12, 8, 12, 30))
        #expect(night.stepped(.hour, .up) == Fixtures.date(2026, 12, 9, 0, 30))
        #expect(morning.stepped(.dayPeriod, .up) == Fixtures.date(2026, 12, 8, 23, 30))
        #expect(night.stepped(.dayPeriod, .up) == Fixtures.date(2026, 12, 8, 11, 30))
    }

    @Test func theMinuteAndTheSecondCarry() {
        let field = Self.field(Fixtures.date(2026, 12, 8, 23, 59, 59), .hourMinuteSecond)

        #expect(field.stepped(.minute, .up) == Fixtures.date(2026, 12, 9, 0, 0, 59))
        #expect(field.stepped(.second, .up) == Fixtures.date(2026, 12, 9, 0, 0, 0))
    }

    @Test func aStepAtALimitStaysOnTheLimit() {
        let allowed = Fixtures.date(2026, 12, 10)...Fixtures.date(2026, 12, 20, 23)
        let field = Self.field(Fixtures.date(2026, 12, 20, 12), .yearMonthDay)

        #expect(field.stepped(.day, .up, allowed: allowed) == allowed.upperBound)
        #expect(field.stepped(.month, .up, allowed: allowed) == allowed.upperBound)
        #expect(field.stepped(.month, .down, allowed: allowed) == allowed.lowerBound)
    }

    @Test func steppingSkipsTheHourThatDaylightSavingRemoves() {
        let early = Fixtures.date(2027, 3, 14, 1, 30, in: Fixtures.newYork)
        let field = Self.field(early, .hourMinute, timeZone: Fixtures.newYork)

        #expect(field.stepped(.hour, .up) == Fixtures.date(2027, 3, 14, 3, 30, in: Fixtures.newYork))
    }

    @Test func aHebrewCommonYearSkipsTheLeapMonth() {
        let common = Self.field(
            Fixtures.month(.hebrew, year: 5786, month: 5), .yearMonthDay, calendar: .hebrew, locale: "he_IL")
        let leap = Self.field(
            Fixtures.month(.hebrew, year: 5787, month: 5), .yearMonthDay, calendar: .hebrew, locale: "he_IL")
        let hebrew = Fixtures.calendar(.hebrew)

        #expect(hebrew.component(.month, from: common.stepped(.month, .up)) == 7)
        #expect(hebrew.component(.month, from: leap.stepped(.month, .up)) == 6)
    }

    @Test func theGregorianEraTogglesAndKeepsTheYear() {
        let field = Self.field(Fixtures.date(2026, 12, 8), [.yearMonthDay, .era])
        let stepped = Fixtures.calendar().dateComponents([.era, .year, .month, .day], from: field.stepped(.era, .up))

        #expect(stepped == DateComponents(era: 0, year: 2026, month: 12, day: 8))
    }

    // MARK: - Widths

    @Test func everyTextOfASegmentIsListedForItsWidth() {
        let field = Self.field(afternoon, [.yearMonthDay, .hourMinuteSecond])

        let twoDigits = { (value: Int) in value < 10 ? "0\(value)" : "\(value)" }
        #expect(field.possibleTexts(of: .day) == Set((1...31).map(twoDigits)))
        #expect(field.possibleTexts(of: .month) == Set((1...12).map(twoDigits)))
        #expect(field.possibleTexts(of: .hour) == Set((1...12).map(String.init)))
        #expect(field.possibleTexts(of: .minute).count == 60)
        #expect(field.possibleTexts(of: .dayPeriod) == ["AM", "PM"])
        #expect(field.possibleTexts(of: .year).contains("8888"))
        #expect(field.possibleTexts(of: .era).isEmpty)
    }

    @Test func theTextsOfASegmentDoNotDependOnTheDate() {
        let other = Fixtures.date(2027, 2, 1)
        for part in DateFieldSegments.Field.allCases {
            #expect(
                Self.field(afternoon, [.yearMonthDay, .hourMinuteSecond]).possibleTexts(of: part)
                    == Self.field(other, [.yearMonthDay, .hourMinuteSecond]).possibleTexts(of: part))
        }
    }

    /// The texts of a part are formatted once for a calendar and a format, and a field on
    /// another date reads the same ones: formatting them was most of the time a control took to
    /// be made (#146).
    @Test func theTextsOfAPartAreFormattedOnceForACalendarAndAFormat() {
        let kept = PossibleTexts()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let key = PossibleTexts.Key(calendar: calendar, symbol: "mm", field: .minute)
        var formatted = 0
        let make: () -> Set<String> = {
            formatted += 1
            return ["00", "59"]
        }

        #expect(kept.texts(for: key, make: make) == ["00", "59"])
        #expect(kept.texts(for: key, make: make) == ["00", "59"])
        #expect(formatted == 1)
        // Another format, or another calendar, has its own texts.
        _ = kept.texts(for: PossibleTexts.Key(calendar: calendar, symbol: "m", field: .minute), make: make)
        calendar.timeZone = TimeZone(secondsFromGMT: 3600) ?? .gmt
        _ = kept.texts(for: PossibleTexts.Key(calendar: calendar, symbol: "mm", field: .minute), make: make)
        #expect(formatted == 3)
    }

    @Test func aHebrewMonthSegmentListsItsLeapMonth() {
        let field = Self.field(afternoon, .yearMonthDay, calendar: .hebrew)

        #expect(field.possibleTexts(of: .month).contains("Adar I"))
        #expect(field.possibleTexts(of: .month).contains("Adar II"))
    }

    @Test func aJapaneseFieldListsItsErasAndATwoDigitYear() {
        let field = Self.field(afternoon, .yearMonthDay, calendar: .japanese, locale: "ja_JP")

        #expect(field.possibleTexts(of: .era).contains("R"))
        #expect(field.possibleTexts(of: .year).contains("88"))
    }

    /// The native field keeps the room of two ideographs for the Japanese era in every locale,
    /// not the room of the widest of all the eras, such as the four ideographs of `神護景雲` (#42).
    @Test(arguments: ["ja_JP", "en_US"])
    func theJapaneseEraIsMeasuredWithTheErasSinceMeiji(locale: String) throws {
        let field = Self.field(afternoon, .yearMonthDay, calendar: .japanese, locale: locale)
        let shown = try #require(field.segments.first { $0.field == .era }?.text)

        #expect(field.possibleTexts(of: .era) == Set(["明治", "大正", "昭和", "平成", "令和", shown]))
    }

    /// The Republic of China calendar keeps the room of its widest era and of a year of four
    /// digits, as the native field.
    @Test func theRepublicOfChinaEraIsMeasuredWithBothErasAndAFourDigitYear() {
        let field = Self.field(afternoon, .yearMonthDay, calendar: .republicOfChina, locale: "zh_TW")

        #expect(field.possibleTexts(of: .era) == ["民國前", "民國"])
        #expect(field.possibleTexts(of: .year).contains("8888"))
        #expect(field.placeholder(of: .year) == "----")
    }
}
