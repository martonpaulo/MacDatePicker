import AppKit
import Testing

@testable import MacDatePicker

/// Where the text styles draw each segment's text inside its rectangle. A segment is as wide as
/// its widest text, so a shorter text must stay beside the text it is read with, and a field with
/// no date must have its marks where the digits would be.
@Suite struct FieldTextPlacementTests {
    private typealias Harness = FieldHarness

    private static let tolerance: CGFloat = 0.01

    private static func fitted(_ harness: Harness) -> Harness {
        harness.control.sizeToFit()
        harness.control.layoutSubtreeIfNeeded()
        return harness
    }

    /// The runs of each segment's text, in the order of the segments.
    private static func runs(of field: DateFieldView) -> [[TextRun]] {
        let rects = field.segmentRects()
        return field.segments.segments.enumerated().map { index, segment in
            field.textRuns(of: segment, at: index, in: rects[index])
        }
    }

    /// The room between a segment's text and the rectangle of the segment it is read with: the
    /// next one in reading order, or the one before for the last. A text that fills its rectangle
    /// leaves none; a right-to-left line draws some of those away from the segment read next.
    private static func room(at index: Int, in field: DateFieldView) throws -> CGFloat {
        let rects = field.segmentRects()
        let runs = runs(of: field)[index]
        let first = try #require(runs.first)
        let last = try #require(runs.last)
        if last.maxX - first.x > rects[index].width - tolerance { return 0 }
        let neighbour = rects[index + 1 < rects.count ? index + 1 : index - 1]
        return min(abs(last.maxX - neighbour.minX), abs(first.x - neighbour.maxX))
    }

    @Test(arguments: ["en_US", "de_DE", "ja_JP", "ar"])
    func aWeekdayFormatReadsAsTheFormatterWritesIt(locale: String) throws {
        let harness = Harness(.yearMonthDay, locale: locale)
        harness.control.fieldFormat = MacDatePickerFieldFormat(weekday: .abbreviated)
        let field = Self.fitted(harness).field
        let formatter = DateFormatter()
        formatter.calendar = harness.calendar
        formatter.locale = Locale(identifier: locale)
        formatter.timeZone = harness.calendar.timeZone
        formatter.setLocalizedDateFormatFromTemplate("yMdEEE")

        // One week, so every name of a day is drawn, and a day of one digit and of two.
        for day in 5...11 {
            let date = Harness.date(2026, 3, day)
            harness.control.dateValue = date

            #expect(harness.text == formatter.string(from: date))
            // No room opens between a text and the separator read after it.
            for index in field.segments.segments.indices {
                let room = try Self.room(at: index, in: field)
                #expect(room < Self.tolerance, "\(locale), day \(day), segment \(index): \(room)")
            }
        }
    }

    @Test(arguments: [("en_US", Calendar.Identifier.hebrew), ("ja_JP", .japanese), ("ar_SA", .islamicUmmAlQura)])
    func aWordStaysBesideTheTextReadAfterIt(locale: String, calendar: Calendar.Identifier) throws {
        let field = Self.fitted(Harness(locale: locale, calendar: calendar)).field

        for index in field.segments.segments.indices {
            let room = try Self.room(at: index, in: field)
            #expect(room < Self.tolerance, "\(locale), segment \(index): \(room)")
        }
    }

    @Test func anEmptyFieldHasItsSeparatorsAndItsMarksWhereAFilledOneHasItsDigits() throws {
        let harness = Harness([.yearMonthDay, .hourMinute])
        harness.control.selectionKind = .optionalDate
        let field = Self.fitted(harness).field
        let size = harness.control.intrinsicContentSize
        let filled = field.segmentRects()

        harness.control.selectedDate = nil

        #expect(harness.text == "--/--/----, --:--\u{202F}--")
        #expect(harness.control.intrinsicContentSize == size)
        let rects = field.segmentRects()
        #expect(rects == filled)
        for (index, segment) in field.segments.segments.enumerated() where segment.field == nil {
            #expect(rects[index].minX == filled[index].minX)
        }

        let runs = Self.runs(of: field)
        for (index, segment) in field.segments.segments.enumerated() {
            guard let part = segment.field else { continue }
            let marks = runs[index]
            guard part != .dayPeriod else {
                // A word has no digits to stand for: its marks stay beside the time.
                #expect(try Self.room(at: index, in: field) < Self.tolerance)
                continue
            }
            // One mark in the place of each digit: the marks share the segment's width evenly.
            let cell = rects[index].width / CGFloat(marks.count)
            #expect(marks.count == harness.text(of: part)?.count)
            for (place, mark) in marks.enumerated() {
                let middle = rects[index].minX + cell * (CGFloat(place) + 0.5)
                #expect(abs((mark.x + mark.maxX) / 2 - middle) < Self.tolerance, "\(part), mark \(place)")
            }
        }
    }
}
