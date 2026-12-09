import AppKit
import MacDatePickerKit
import Testing

@testable import MacDatePicker

/// Where the text styles draw each segment's text inside its rectangle. A segment is as wide as
/// its widest text, so a shorter text must stay beside the text it is read with, and a field with
/// no date must have its marks where the digits would be.
@Suite struct FieldTextPlacementTests {
    private typealias Harness = FieldHarness

    private static let tolerance: CGFloat = 0.01
    /// The pixels in a point of the window each field stands in, and one pixel in points: a
    /// segment stands on whole pixels, so its text and the next segment can be a pixel apart (#145).
    private static let scale: CGFloat = 2
    private static let pixel = 1 / scale

    private static func fitted(_ harness: Harness) -> Harness {
        if harness.control.window == nil { _ = Offscreen.window(holding: harness.control, scale: scale) }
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
    /// to a pixel leaves none; a right-to-left line draws some of those away from the segment read next.
    private static func room(at index: Int, in field: DateFieldView) throws -> CGFloat {
        let rects = field.segmentRects()
        let runs = runs(of: field)[index]
        let first = try #require(runs.first)
        let last = try #require(runs.last)
        if last.maxX - first.x > rects[index].width - pixel - tolerance { return 0 }
        let neighbour = rects[index + 1 < rects.count ? index + 1 : index - 1]
        return min(abs(last.maxX - neighbour.minX), abs(first.x - neighbour.maxX))
    }

    /// Each segment stands on the pixels of its window, as on the native field: its left edge
    /// goes down to a pixel, its width and its top edge go up to one. A number and a day period
    /// that ends the line end at the right edge of their rectangle, and a fixed text starts at
    /// the left edge of its own (#145). The text is drawn on the top edge of its rectangle, so
    /// in a field of 21 points the line of 16 stands half a point higher on a screen of two
    /// pixels a point than on a screen of one.
    @Test(arguments: [1, 2])
    func eachSegmentStandsOnThePixelsOfItsWindow(scale: Int) throws {
        let scale = CGFloat(scale)
        let harness = Harness(
            [.yearMonthDay, .hourMinute], forcedClock: DateFieldFormat.HourCycle.forced(by: .standard))
        _ = Offscreen.window(holding: harness.control, scale: scale)
        let field = Self.fitted(harness).field
        let rects = field.segmentRects()
        let runs = Self.runs(of: field)

        try #require(field.bounds.height == 21 && FieldMetrics.lineHeight(of: field.font) == 16)
        for (index, segment) in field.segments.segments.enumerated() {
            let rect = rects[index]
            let run = try #require(runs[index].first)
            #expect(rect.minY == (scale == 2 ? 2.5 : 3), "\(segment.text)")
            for edge in [rect.minX, rect.maxX] {
                #expect((edge * scale).rounded() == edge * scale, "\(segment.text): \(edge)")
            }
            if segment.field == nil {
                #expect(run.x == rect.minX, "\(segment.text)")
            } else {
                #expect(abs(run.maxX - rect.maxX) < Self.tolerance, "\(segment.text)")
            }
        }
        // The text of the day period is narrower than its room, so a text at the left edge fails.
        let period = try #require(field.segments.segments.firstIndex { $0.field == .dayPeriod })
        #expect(runs[period][0].x - rects[period].minX > Self.tolerance)

        // The mark of the month, as measured on the native field in a key window, which no test
        // may have: a point past the month on each side, on the nearest pixels, and on a screen
        // of one pixel a point a point above the text.
        let mark = try #require(field.markRect(of: .month))
        #expect(
            mark
                == (scale == 2
                    ? CGRect(x: 1.5, y: 2.5, width: 18, height: 16) : CGRect(x: 2, y: 2, width: 18, height: 16)))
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
                #expect(room <= Self.pixel + Self.tolerance, "\(locale), day \(day), segment \(index): \(room)")
            }
        }
    }

    @Test(arguments: [("en_US", Calendar.Identifier.hebrew), ("ja_JP", .japanese), ("ar_SA", .islamicUmmAlQura)])
    func aWordStaysBesideTheTextReadAfterIt(locale: String, calendar: Calendar.Identifier) throws {
        let field = Self.fitted(Harness(locale: locale, calendar: calendar)).field

        // The era starts at the leading edge of its room instead.
        for (index, segment) in field.segments.segments.enumerated() where segment.field != .era {
            let room = try Self.room(at: index, in: field)
            #expect(room <= Self.pixel + Self.tolerance, "\(locale), segment \(index): \(room)")
        }
    }

    /// The native field draws the era at the leading edge of the room it keeps for it, and the
    /// year beside the separator after it (#42).
    @Test(arguments: [("ja_JP", Calendar.Identifier.japanese), ("zh_TW", .republicOfChina)])
    func theEraStartsAtTheLeadingEdgeOfItsRoom(locale: String, calendar: Calendar.Identifier) throws {
        let field = Self.fitted(Harness(.yearMonthDay, locale: locale, calendar: calendar)).field
        let era = try #require(field.segments.segments.firstIndex { $0.field == .era })
        let rect = field.segmentRects()[era]
        let text = try #require(Self.runs(of: field)[era].first)

        // The era's text is narrower than its room, so a text drawn at the trailing edge fails.
        #expect(text.width < rect.width - Self.tolerance, "\(locale)")
        #expect(abs(text.x - rect.minX) < Self.tolerance, "\(locale)")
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
                // A word has no digits to stand for: its marks are one group in its middle.
                let group = try #require(marks.first)
                #expect(marks.count == 1)
                #expect(abs((group.x + group.maxX) / 2 - rects[index].midX) < Self.tolerance)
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

    /// The period is the last segment in `en_US` and the first of the time in `ko_KR`.
    @Test(arguments: ["en_US", "ko_KR"])
    func theMarksOfThePeriodReadAsAGroupOfTheirOwnInAnEmptyField(locale: String) throws {
        let harness = Harness([.yearMonthDay, .hourMinute], locale: locale)
        harness.control.selectionKind = .optionalDate
        let field = Self.fitted(harness).field
        harness.control.selectedDate = nil
        let segments = field.segments.segments
        let rects = field.segmentRects()
        let runs = Self.runs(of: field)

        // No mark is drawn in the place of a separator.
        for (index, segment) in segments.enumerated() where segment.field != nil {
            for run in runs[index] {
                #expect(run.x >= rects[index].minX - Self.tolerance && run.maxX <= rects[index].maxX + Self.tolerance)
            }
        }

        // The separator between the period and the time stays clear, with room on the period's
        // side too, so the two groups of marks do not read as one.
        let period = try #require(segments.firstIndex { $0.field == .dayPeriod })
        let separator = period + 1 < segments.count ? period + 1 : period - 1
        let time = separator + (separator - period)
        #expect(segments[separator].field == nil && segments[time].field != nil)
        let periodMarks = try #require(runs[period].first)
        let timeMarks = runs[time]
        let nearest = try #require(time < period ? timeMarks.last : timeMarks.first)
        let gap = time < period ? periodMarks.x - nearest.maxX : nearest.x - periodMarks.maxX
        #expect(gap >= rects[separator].width)
        let insideThePeriod = min(periodMarks.x - rects[period].minX, rects[period].maxX - periodMarks.maxX)
        #expect(insideThePeriod > Self.tolerance, "\(locale): the marks touch the separator")
    }
}
