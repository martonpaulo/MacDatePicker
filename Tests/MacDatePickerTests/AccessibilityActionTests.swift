import AppKit
import MacDatePickerKit
import Testing

@testable import MacDatePicker

/// What assistive technology can do with the month and the clock, and what it reads: the actions
/// keep the limits of a click, and the words come from Foundation (#59).
@Suite struct AccessibilityActionTests {
    private typealias Harness = FieldHarness

    /// December 2026 in the graphical style, with the 18th refused.
    private static func harness(_ kind: MacDatePickerSelectionKind = .native) -> Harness {
        let harness = Harness(.yearMonthDay)
        harness.control.datePickerStyle = .clockAndCalendar
        harness.control.selectionKind = kind
        let calendar = harness.calendar
        harness.control.canSelectDate = { calendar.component(.day, from: $0) != 18 }
        harness.control.layoutSubtreeIfNeeded()
        harness.reset()
        return harness
    }

    private static func elements(of month: MonthView) -> [NSAccessibilityElement] {
        month.accessibilityChildren() as? [NSAccessibilityElement] ?? []
    }

    /// The element of a day, by the words of its date.
    private static func day(_ words: String, in month: MonthView) throws -> NSAccessibilityElement {
        try #require(
            elements(of: month).dropFirst(MonthNavigationControl.allCases.count).first {
                $0.accessibilityLabel()?.contains(words) ?? false
            })
    }

    @Test(arguments: [MacDatePickerSelectionKind.native, .optionalDate, .multipleDates, .weekOfYear])
    func aPressOnARefusedDayChangesNothing(kind: MacDatePickerSelectionKind) throws {
        let harness = Self.harness(kind)
        let control = harness.control
        let before = (control.dateValue, control.selectedDate, control.selectedDates, control.selectedWeekOfYear)
        let refused = try Self.day("December 18, 2026", in: control.graphical.monthView)

        #expect(!refused.isAccessibilityEnabled())
        _ = refused.accessibilityPerformPress()

        #expect(control.dateValue == before.0)
        #expect(control.selectedDate == before.1)
        #expect(control.selectedDates == before.2)
        #expect(control.selectedWeekOfYear == before.3)
        #expect(harness.receiver.actions == 0)
    }

    @Test func aPressOnAnAllowedDayStillPicksIt() throws {
        let harness = Self.harness()
        let allowed = try Self.day("December 21, 2026", in: harness.control.graphical.monthView)

        #expect(allowed.accessibilityPerformPress())
        #expect(harness.control.dateValue == Harness.date(2026, 12, 21))
        #expect(harness.receiver.actions == 1)
    }

    @Test func anArrowWithNoMonthToGoToIsReportedDisabled() {
        let harness = Self.harness()
        let month = harness.control.graphical.monthView
        let arrows = { Self.elements(of: month).prefix(MonthNavigationControl.allCases.count) }
        #expect(arrows().map { $0.isAccessibilityEnabled() } == [true, false, true])

        harness.control.minDate = Harness.date(2026, 12, 1, 0, 0, 0)
        harness.control.maxDate = Harness.date(2026, 12, 31, 0, 0, 0)

        let enabled = arrows().map { $0.isAccessibilityEnabled() }
        #expect(enabled.count == 3)
        #expect(enabled[MonthNavigationControl.previous.rawValue] == false)
        #expect(enabled[MonthNavigationControl.today.rawValue] == false)
        #expect(enabled[MonthNavigationControl.next.rawValue] == false)
    }

    /// The dot has nothing to do while the selected date's month is shown, or today's month while
    /// no date is selected (#189).
    @Test func theDotIsAvailableOnlyWhileAnotherMonthIsShown() {
        let harness = Self.harness()
        let month = harness.control.graphical.monthView
        let dot = { Self.elements(of: month)[MonthNavigationControl.today.rawValue] }
        #expect(!dot().isAccessibilityEnabled())

        month.navigate(.next)
        #expect(dot().isAccessibilityEnabled())
        #expect(dot().accessibilityPerformPress())
        #expect(month.model.displayedMonth == harness.control.dateValue && !dot().isAccessibilityEnabled())

        harness.control.selectionKind = .optionalDate
        harness.control.selectedDate = nil
        month.navigate(.today)
        #expect(!dot().isAccessibilityEnabled())
        month.navigate(.previous)
        #expect(dot().isAccessibilityEnabled())
    }

    @Test func theMonthPostsANewMonthAndANewDayAndReportsTheSelectedDay() throws {
        let harness = Self.harness()
        let month = harness.control.graphical.monthView
        let heard = PostedNotifications(listeningTo: month)

        month.navigate(.next)
        #expect(heard.posted == [.layoutChanged])

        heard.posted = []
        #expect(try Self.day("January 5, 2027", in: month).accessibilityPerformPress())
        #expect(heard.posted.contains(.valueChanged))
        #expect(!heard.posted.contains(.layoutChanged))
        let selected = try #require(month.accessibilitySelectedChildren() as? [NSAccessibilityElement])
        #expect(selected.count == 1)
        #expect(selected.first?.accessibilityLabel()?.contains("January 5, 2027") == true)
    }

    @Test func aSteppedSegmentPostsItsNewValue() {
        let harness = Harness()
        let heard = PostedNotifications(listeningTo: harness.field)
        harness.field.select(.day)
        heard.posted = []

        harness.field.step(.up)

        #expect(harness.control.dateValue == Harness.date(2026, 12, 18))
        #expect(heard.posted == [.valueChanged])
    }

    /// The ring sits on the selected day, else on today in its month, else on the month's first
    /// day, so the month always shows that it has the focus.
    @Test func theMonthShowsItsFocusWithNoSelectedDayInIt() throws {
        let harness = Self.harness(.optionalDate)
        let month = harness.control.graphical.monthView
        let days = { month.grid.days }
        let selected = harness.calendar.startOfDay(for: Harness.date(2026, 12, 17))
        let seventeenth = try #require(days().firstIndex { $0.date == selected })
        #expect(month.focusRingMaskBounds == month.markRect(at: seventeenth))

        month.navigate(.next)
        let first = try #require(days().firstIndex { $0.isInDisplayedMonth })
        #expect(month.focusRingMaskBounds == month.markRect(at: first))

        month.navigate(.previous)
        _ = month.clearOptionalDate()
        #expect(month.model.extras.isEmpty)
        let today = try #require(days().firstIndex { $0.isToday })
        #expect(month.focusRingMaskBounds == month.markRect(at: today))
    }

    @Test func theLabelOfTodaySaysSoInTheWordsOfFoundation() throws {
        let harness = Self.harness()
        harness.control.now = { Harness.date(2026, 12, 9) }
        let month = harness.control.graphical.monthView

        let today = try Self.day("December 9, 2026", in: month)
        let other = try Self.day("December 10, 2026", in: month)
        #expect(today.accessibilityLabel() == "Today, Wednesday, December 9, 2026")
        #expect(other.accessibilityLabel() == "Thursday, December 10, 2026")
    }

    @Test func aDurationHasItsLengthInWordsAsTheValueDescription() {
        let harness = Harness(locale: "en_US")
        harness.control.selectionKind = .duration
        harness.control.duration = 3_723

        #expect(harness.control.accessibilityValueDescription() == "1 hour, 2 minutes, 3 seconds")
    }

    @Test func atTwelveAPressOnTheHourHandTakesTheHourHand() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let noon = calendar.date(from: DateComponents(year: 2026, month: 12, day: 17, hour: 12)) ?? .distantPast
        let clock = ClockView(
            model: ClockView.Model(date: noon, calendar: calendar, locale: Locale(identifier: "en_US")))
        clock.frame.size = ClockMetrics.size

        #expect(clock.hand(at: clock.point(atAngle: 0, distance: ClockMetrics.hourHand.length / 2)) == .hour)
        let pastTheHourHand = (ClockMetrics.hourHand.length + ClockMetrics.minuteHand.length) / 2
        #expect(clock.hand(at: clock.point(atAngle: 0, distance: pastTheHourHand)) == .minute)
    }

    // MARK: The arrows' words

    /// The two arrows are named by Foundation's words for one month back and forward, as UIKit
    /// names those of `UICalendarView`, with no month name; the month they lead to is their help,
    /// and the middle button keeps the date it leads to (#90).
    @Test(arguments: ["en_US", "pt_BR"])
    func theArrowsAreNamedInWordsWithNoMonthName(locale identifier: String) throws {
        let harness = Harness(.yearMonthDay, locale: identifier)
        harness.control.datePickerStyle = .clockAndCalendar
        harness.control.layoutSubtreeIfNeeded()
        let locale = Locale(identifier: identifier)
        let arrows = Array(Self.elements(of: harness.control.graphical.monthView).prefix(3))
        let words = RelativeDateTimeFormatter()
        words.dateTimeStyle = .named
        words.calendar = harness.calendar
        words.locale = locale
        var calendar = harness.calendar
        calendar.locale = locale
        let monthNames = (calendar.monthSymbols + calendar.standaloneMonthSymbols).map { $0.lowercased() }

        let before = try #require(arrows.first?.accessibilityLabel())
        let after = try #require(arrows.last?.accessibilityLabel())
        #expect(before == words.localizedString(from: DateComponents(month: -1)))
        #expect(after == words.localizedString(from: DateComponents(month: 1)))
        for label in [before, after] {
            #expect(!monthNames.contains { label.lowercased().contains($0) }, "\(label)")
        }
        #expect(arrows.first?.accessibilityHelp()?.contains("2026") == true)
        #expect(arrows.last?.accessibilityHelp()?.contains("2027") == true)
        #expect(arrows[1].accessibilityLabel()?.contains("2026") == true)
    }

    @Test func theArrowsReadTheMeasuredWords() throws {
        for (identifier, expected) in [
            ("en_US", ["last month", "next month"]), ("pt_BR", ["mês passado", "próximo mês"]),
        ] {
            let harness = Harness(.yearMonthDay, locale: identifier)
            harness.control.datePickerStyle = .clockAndCalendar
            harness.control.layoutSubtreeIfNeeded()
            let arrows = Self.elements(of: harness.control.graphical.monthView).prefix(3)
            #expect([arrows.first?.accessibilityLabel(), arrows.last?.accessibilityLabel()] == expected)
        }
    }
}
