import AppKit
import MacDatePicker
import SwiftUI
import Testing

// The code examples of the README and of the articles in `Sources/MacDatePicker/MacDatePicker.docc`,
// copied here as written, so the compiler checks each one against the public API (#25). A change
// here changes the example in the document too.

// MARK: - README.md and GettingStarted.md

private struct EventForm: View {
    @State private var start = Date.now

    var body: some View {
        MacDatePicker(
            "Start",
            selection: $start,
            displayedComponents: [.date, .hourAndMinute]
        )
        .macDatePickerStyle(.graphical)
    }
}

private func makeStartPicker() -> MacDatePickerControl {
    let picker = MacDatePickerControl(frame: .zero)
    picker.datePickerStyle = .clockAndCalendar
    picker.datePickerElements = [.yearMonthDay, .hourMinute]
    picker.dateValue = .now
    picker.sizeToFit()
    return picker
}

// MARK: - DurationField.md

private func makeTimerField() -> MacDatePickerControl {
    let picker = MacDatePickerControl(frame: .zero)
    picker.selectionKind = .duration
    picker.maxDuration = 99 * 3_600 + 59 * 60 + 59
    picker.duration = 25 * 60
    picker.sizeToFit()
    return picker
}

private struct TimerForm: View {
    @State private var length = Duration.seconds(25 * 60)

    var body: some View {
        MacDatePicker(
            "Length",
            duration: $length,
            maxDuration: .seconds(8 * 3_600)
        )
    }
}

// MARK: - ReplacingTheNativeDatePicker.md

private struct ReplacedForm: View {
    @State private var start = Date.now

    var body: some View {
        MacDatePicker(
            "Start",
            selection: $start,
            in: Date.now...,
            displayedComponents: .date
        )
        .macDatePickerStyle(.compact)
    }
}

// MARK: - Styles.md

private struct LabelAboveStyle: MacDatePickerStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading) {
            configuration.label
                .font(.headline)
            MacGraphicalDatePickerStyle()
                .makeBody(configuration: configuration)
                .labelsHidden()
        }
    }
}

private struct StyledForm: View {
    @State private var start = Date.now

    var body: some View {
        MacDatePicker(
            "Start",
            selection: $start,
            displayedComponents: .date
        )
        .macDatePickerStyle(LabelAboveStyle())
    }
}

// MARK: - FieldFormat.md

private func makeDueDateField() -> MacDatePickerControl {
    let picker = MacDatePickerControl(frame: .zero)
    picker.datePickerElements = [.yearMonthDay, .hourMinute]
    picker.fieldFormat = MacDatePickerFieldFormat(
        leadingZeros: true,
        weekday: .abbreviated,
        hourCycle: .twentyFourHour
    )
    picker.selectionKind = .optionalDate
    picker.selectedDate = nil
    return picker
}

private struct DueDateForm: View {
    @State private var due: Date?
    private let format = MacDatePickerFieldFormat(leadingZeros: true)

    var body: some View {
        MacDatePicker(
            "Due",
            selection: $due,
            displayedComponents: .date
        )
        .macDatePickerFieldFormat(format)
    }
}

// MARK: - SelectionKinds.md

private struct TripForm: View {
    @State private var days: Set<DateComponents> = []
    @State private var week = Calendar.current.dateComponents(
        [.yearForWeekOfYear, .weekOfYear],
        from: .now
    )

    var body: some View {
        MacMultiDatePicker("Days", selection: $days)
        MacDatePicker("Week", weekOfYear: $week)
    }
}

private func makeDaysPicker() -> MacDatePickerControl {
    let picker = MacDatePickerControl(frame: .zero)
    picker.datePickerStyle = .clockAndCalendar
    picker.datePickerElements = .yearMonthDay
    picker.selectionKind = .multipleDates
    picker.selectedDates = [
        DateComponents(year: 2026, month: 12, day: 24),
        DateComponents(year: 2026, month: 12, day: 31),
    ]
    return picker
}

// MARK: - MarksAndUnavailableDays.md

private func makeWorkdayPicker() -> MacDatePickerControl {
    let picker = MacDatePickerControl(frame: .zero)
    picker.datePickerStyle = .clockAndCalendar
    picker.datePickerElements = .yearMonthDay
    picker.canSelectDate = { date in
        !Calendar.current.isDateInWeekend(date)
    }
    picker.dayMark = { date in
        let today = Calendar.current.isDateInToday(date)
        return today ? MacDatePickerMark.dot(color: .systemRed) : nil
    }
    return picker
}

private struct WorkdayForm: View {
    @State private var day = Date.now

    var body: some View {
        MacDatePicker(
            "Day",
            selection: $day,
            displayedComponents: .date
        )
        .macDatePickerStyle(.graphical)
        .macDatePickerSelectableDates { date in
            !Calendar.current.isDateInWeekend(date)
        }
        .macDatePickerDayMarks { date in
            let today = Calendar.current.isDateInToday(date)
            return today ? MacDatePickerMark.dot() : nil
        }
    }
}

// MARK: - MinuteInterval.md

private struct MeetingForm: View {
    @State private var start = Date.now

    var body: some View {
        MacDatePicker(
            "Start",
            selection: $start,
            displayedComponents: .hourAndMinute
        )
        .macDatePickerMinuteInterval(15)
    }
}

// MARK: - MonthYearJump.md

private struct BirthdayForm: View {
    @State private var birthday = Date.now

    var body: some View {
        MacDatePicker(
            "Birthday",
            selection: $birthday,
            in: ...Date.now,
            displayedComponents: .date
        )
        .macDatePickerStyle(.graphical)
        .macDatePickerMonthYearJump()
    }
}

private struct PlannerMonth: View {
    @State private var day = Date.now
    @State private var month = DateComponents()

    var body: some View {
        MacDatePicker(
            "Day",
            selection: $day,
            displayedComponents: .date
        )
        .macDatePickerStyle(.graphical)
        .macDatePickerVisibleDateComponents($month)
        Button("January 2027") {
            month = DateComponents(year: 2027, month: 1)
        }
    }
}

// MARK: - LookInSwiftUI.md

private struct PlainForm: View {
    @State private var start = Date.now

    var body: some View {
        MacDatePicker(
            "Start",
            selection: $start,
            displayedComponents: .date
        )
        .macDatePickerBordered()
        .macDatePickerBackground(Color(nsColor: .textBackgroundColor))
        .macDatePickerTextColor(.secondary)
        .tint(.orange)
        .controlSize(.small)
    }
}

// MARK: - CopyAndPaste.md

private struct ReadOnlyClipboardForm: View {
    @State private var start = Date.now

    var body: some View {
        MacDatePicker("Start", selection: $start)
            .macDatePickerCopyAndPaste(false)
    }
}

// MARK: - Undo.md

private struct UndoableForm: View {
    @State private var start = Date.now

    var body: some View {
        MacDatePicker("Start", selection: $start)
            .macDatePickerUndo()
    }
}

// MARK: - SelectedElement.md

private func focusDay(
    of picker: MacDatePickerControl,
    in window: NSWindow
) -> Bool {
    picker.datePickerElements = .yearMonthDay
    picker.selectedElement = .day
    return window.makeFirstResponder(picker)
}

private struct DayFirstForm: View {
    @State private var date = Date.now
    @State private var element: MacDatePickerElement? = .day

    var body: some View {
        MacDatePicker(
            "Date",
            selection: $date,
            displayedComponents: .date
        )
        .macDatePickerSelectedElement($element)
    }
}

// MARK: - CocoaBindings.md

private final class Event: NSObject {
    @objc dynamic var start = Date(timeIntervalSinceReferenceDate: 0)
}

private func bindStart(of picker: MacDatePickerControl, to event: Event) {
    picker.bind(
        .value,
        to: event,
        withKeyPath: #keyPath(Event.start),
        options: nil
    )
}

// MARK: - Seconds.md

private struct AlarmForm: View {
    @State private var time = Date.now

    var body: some View {
        MacDatePicker(
            "Alarm",
            selection: $time,
            displayedComponents: .hourAndMinute
        )
        .macDatePickerSeconds()
    }
}

// MARK: - RightToLeftAndCalendars.md

private struct HebrewCalendarForm: View {
    @State private var date = Date.now

    var body: some View {
        MacDatePicker(
            "Date",
            selection: $date,
            displayedComponents: .date
        )
        .environment(\.calendar, Calendar(identifier: .hebrew))
        .environment(\.locale, Locale(identifier: "he_IL"))
        .environment(\.layoutDirection, .rightToLeft)
    }
}

private func makeHijriPicker() -> MacDatePickerControl {
    let picker = MacDatePickerControl(frame: .zero)
    picker.calendar = Calendar(identifier: .islamicUmmAlQura)
    picker.locale = Locale(identifier: "ar_SA")
    picker.datePickerElements = .yearMonthDay
    return picker
}

// MARK: - The checks

@Suite struct DocumentationExampleTests {
    /// Lays a view out once, as a window would, and returns its fitting size.
    private static func fittingSize(of view: some View) -> NSSize {
        let host = NSHostingView(rootView: view)
        host.layoutSubtreeIfNeeded()
        return host.fittingSize
    }

    @Test func everySwiftUIExampleLaysOut() {
        let sizes = [
            Self.fittingSize(of: EventForm()),
            Self.fittingSize(of: ReplacedForm()),
            Self.fittingSize(of: StyledForm()),
            Self.fittingSize(of: DueDateForm()),
            Self.fittingSize(of: TripForm()),
            Self.fittingSize(of: WorkdayForm()),
            Self.fittingSize(of: MeetingForm()),
            Self.fittingSize(of: BirthdayForm()),
            Self.fittingSize(of: PlainForm()),
            Self.fittingSize(of: ReadOnlyClipboardForm()),
            Self.fittingSize(of: DayFirstForm()),
            Self.fittingSize(of: AlarmForm()),
            Self.fittingSize(of: HebrewCalendarForm()),
        ]

        #expect(sizes.allSatisfy { $0.width > 0 && $0.height > 0 })
    }

    @Test func theStartPickerShowsTheMonthAndTheClock() {
        let picker = makeStartPicker()

        #expect(picker.datePickerStyle == .clockAndCalendar)
        #expect(picker.datePickerElements == [.yearMonthDay, .hourMinute])
        #expect(picker.frame.width > 0)
    }

    @Test func theDueDateFieldStartsEmptyWithItsFormat() {
        let picker = makeDueDateField()

        #expect(picker.selectedDate == nil)
        #expect(picker.fieldFormat?.weekday == .abbreviated)
        #expect(picker.fieldFormat?.hourCycle == .twentyFourHour)
    }

    @Test func theDaysPickerHoldsTwoDays() {
        #expect(makeDaysPicker().selectedDates.count == 2)
    }

    @Test func theWorkdayPickerRefusesAWeekend() throws {
        let picker = makeWorkdayPicker()
        let canSelect = try #require(picker.canSelectDate)
        let saturday = try #require(Calendar.current.nextWeekend(startingAfter: .now)?.start)

        #expect(!canSelect(saturday))
        #expect(picker.dayMark != nil)
    }

    @Test func aMinuteIntervalOtherThanADivisorOfSixtyIsIgnored() {
        let picker = MacDatePickerControl(frame: .zero)
        picker.minuteInterval = 15
        picker.minuteInterval = 7

        #expect(picker.minuteInterval == 15)
    }

    @Test func theDayIsSelectedForTyping() {
        let picker = MacDatePickerControl(frame: .zero)
        // The window is never shown: it only gives the control a responder chain.
        let window = NSWindow(contentRect: .zero, styleMask: [], backing: .buffered, defer: true)
        window.contentView?.addSubview(picker)

        #expect(focusDay(of: picker, in: window))
        #expect(picker.selectedElement == .day)
    }

    @Test func aBoundModelSetsTheDate() {
        let picker = MacDatePickerControl(frame: .zero)
        let event = Event()
        bindStart(of: picker, to: event)

        event.start = Date(timeIntervalSinceReferenceDate: 86_400)

        #expect(picker.dateValue == Date(timeIntervalSinceReferenceDate: 86_400))
    }

    @Test func theHijriPickerKeepsItsCalendar() {
        let picker = makeHijriPicker()

        #expect(picker.calendar?.identifier == .islamicUmmAlQura)
        #expect(picker.locale?.identifier == "ar_SA")
    }

    @Test func theTimerFieldHoldsItsDuration() {
        let picker = makeTimerField()

        #expect(picker.selectionKind == .duration && picker.duration == 25 * 60)
        #expect(picker.maxDuration == 99 * 3_600 + 59 * 60 + 59)
        _ = TimerForm()
    }
}
