import AppKit
import SwiftUI
import Testing

@testable import MacDatePicker

/// The display format of the text styles, an opt-in: `fieldFormat` on the control. Without it the
/// field is the native one. The instant is Thursday 17 December 2026, 15:30:20 UTC.
@Suite struct FieldFormatTests {
    private typealias Harness = FieldHarness

    private static func harness(
        _ format: MacDatePickerFieldFormat?, _ elements: NSDatePicker.ElementFlags = .yearMonthDay
    ) -> Harness {
        let harness = Harness(elements)
        harness.control.fieldFormat = format
        harness.control.sizeToFit()
        harness.control.layoutSubtreeIfNeeded()
        harness.reset()
        return harness
    }

    @Test func withoutAFormatTheFieldIsTheNativeOne() {
        let harness = Harness()
        let native = harness.text
        let size = harness.control.intrinsicContentSize

        #expect(harness.control.fieldFormat == nil)
        #expect((harness.field.source as? DateFieldSource)?.model.format == .native)
        #expect(native == "12/17/2026, 3:30:20\u{202F}PM")

        // A format with nothing chosen changes nothing, and `nil` gives the native field back.
        harness.control.fieldFormat = MacDatePickerFieldFormat()
        #expect(harness.text == native && harness.control.intrinsicContentSize == size)
        harness.control.fieldFormat = MacDatePickerFieldFormat(weekday: .wide, hourCycle: .twentyFourHour)
        #expect(harness.text == "Thursday, 12/17/2026, 15:30:20")
        harness.control.fieldFormat = nil
        #expect(harness.text == native && harness.control.intrinsicContentSize == size)
        #expect(harness.receiver.actions == 0)
    }

    @Test func theSegmentsStayEditableAndAStepIsCorrect() {
        let harness = Self.harness(MacDatePickerFieldFormat(leadingZeros: true, weekday: .abbreviated))
        #expect(harness.text == "Thu, 12/17/2026")

        // The weekday is the first segment: a step on it moves the day.
        #expect(harness.field.selectedPart == .weekday)
        harness.press(.up)
        #expect(harness.text == "Fri, 12/18/2026")

        harness.type("5", into: .day)
        harness.press(.tab)
        #expect(harness.text == "Sat, 12/05/2026")
        harness.field.select(.month)
        harness.press(.up)
        #expect(harness.text == "Tue, 01/05/2027")
        #expect(harness.control.dateValue == Harness.date(2027, 1, 5))
        #expect(harness.receiver.actions == 3)
    }

    @Test func theFieldKeepsOneSizeForEveryWeekday() {
        let harness = Self.harness(MacDatePickerFieldFormat(weekday: .wide))
        let size = harness.control.intrinsicContentSize

        for day in 18...24 {
            harness.control.dateValue = Harness.date(2026, 12, day)
            #expect(harness.control.intrinsicContentSize == size)
        }
        #expect(size.width > Self.harness(nil).control.intrinsicContentSize.width)
    }

    @Test func theHourTakesTheDigitsOfItsClock() {
        let harness = Self.harness(MacDatePickerFieldFormat(hourCycle: .twentyFourHour), .hourMinute)
        #expect(harness.text == "15:30")

        harness.type("21", into: .hour)
        #expect(harness.text == "21:30")
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17, 21, 30, 20))
    }

    /// The system's 12-hour or 24-hour setting reaches the field as the hour cycle of the
    /// person's locale. The locales here carry the cycle the setting gives, and the last is the
    /// person's own, which differs from the others only on a Mac with that setting changed.
    @Test(arguments: [
        (MacDatePickerFieldFormat.HourCycle.twelveHour, Locale(identifier: "en_US@hours=h23")),
        (.twentyFourHour, Locale(identifier: "de_DE@hours=h12")),
        (.twelveHour, Locale.current), (.twentyFourHour, Locale.current),
    ])
    func theHourCycleWinsOverTheSystemSetting(cycle: MacDatePickerFieldFormat.HourCycle, locale: Locale) {
        let control = MacDatePickerControl(frame: .zero)
        control.locale = locale
        control.timeZone = .gmt
        control.datePickerElements = .hourMinute
        control.dateValue = Harness.date(2026, 12, 17)
        let twelve = cycle == .twelveHour

        control.fieldFormat = MacDatePickerFieldFormat(hourCycle: cycle)

        let segments = control.field.segments
        #expect(segments.usesTwelveHourClock == twelve)
        #expect(segments.fields.contains(.dayPeriod) == twelve)
        #expect(segments.possibleTexts(of: .hour).count == (twelve ? 12 : 24))
    }

    @Test func theYearAloneStepsTheYear() {
        let harness = Self.harness(MacDatePickerFieldFormat(showsYearAlone: true))
        #expect(harness.text == "2026")

        harness.press(.up)
        #expect(harness.control.dateValue == Harness.date(2027, 12, 17))
    }

    @Test func aFieldWithNoDateShowsDashesInTheFormat() {
        let harness = Self.harness(MacDatePickerFieldFormat(leadingZeros: true, weekday: .abbreviated))
        harness.control.selectionKind = .optionalDate
        harness.control.selectedDate = nil

        #expect(harness.text == "--, --/--/----")
    }

    @Test func assistiveTechnologyHasTheWeekdayAsASegment() {
        let harness = Self.harness(MacDatePickerFieldFormat(weekday: .wide))
        let segments = harness.field.accessibilityChildren() as? [NSAccessibilityElement] ?? []

        #expect(segments.first?.accessibilityValue() as? String == "Thursday")
        #expect(segments.count == 4)
    }

    @Test func theModifierReachesTheControl() {
        var extensions = MacDatePickerExtensions()
        #expect(extensions.fieldFormat == nil)
        extensions.fieldFormat = MacDatePickerFieldFormat(leadingZeros: true)
        let control = MacDatePickerControl(frame: .zero)

        extensions.apply(to: control)
        #expect(control.fieldFormat == MacDatePickerFieldFormat(leadingZeros: true))
        MacDatePickerExtensions().apply(to: control)
        #expect(control.fieldFormat == nil)
        _ = MacDatePicker("Start", selection: .constant(.now))
            .macDatePickerFieldFormat(MacDatePickerFieldFormat(weekday: .abbreviated, hourCycle: .twelveHour))
    }

    @Test func threeFormatsAreDrawn() throws {
        let formats = [
            ("zeros-weekday", MacDatePickerFieldFormat(leadingZeros: true, weekday: .abbreviated)),
            ("24-hour", MacDatePickerFieldFormat(leadingZeros: true, hourCycle: .twentyFourHour)),
            ("year-alone", MacDatePickerFieldFormat(showsYearAlone: true)),
        ]
        for (name, format) in formats {
            let harness = Self.harness(format, [.yearMonthDay, .hourMinute])
            harness.control.dateValue = Harness.date(2026, 3, 5, 7, 5, 0)
            try Snapshot.write(harness.control, named: "field-format-\(name)")
        }
    }
}
