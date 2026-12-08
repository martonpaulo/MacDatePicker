import AppKit
import MacDatePickerKit
import Testing

@testable import MacDatePicker

private func sampleView(range: Bool = false) -> GraphicalPickerView {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .gmt
    let start = calendar.date(from: DateComponents(year: 2026, month: 12, day: 17, hour: 10)) ?? .distantPast
    let view = GraphicalPickerView(
        model: GraphicalPickerView.Model(
            date: start, showsTime: true, showsSeconds: true, selectsRange: range, today: start,
            calendar: calendar, locale: Locale(identifier: "en_US")))
    view.layoutSubtreeIfNeeded()
    return view
}

/// What keeps a change cheap, checked without a clock: nothing is formatted again and nothing is
/// built for assistive technology until it asks.
@Suite struct ResponsivenessTests {
    @Test func aNewSelectionReusesTheMonthAndMatchesAFullRecompute() {
        let month = sampleView(range: true).monthView
        let built = month.gridCache.built
        month.press(dayAt: 8)
        month.drag(toDayAt: 19)
        #expect(month.gridCache.built == built, "a new selection builds no grid (#57)")
        let model = month.model
        let full = MonthGrid(
            displaying: model.displayedMonth, selection: model.selection, today: model.today,
            allowed: model.allowed, calendar: model.calendar, locale: model.locale)

        #expect(month.grid == full)
    }

    @Test func anotherTimeReusesTheClockAndMatchesAFullRecompute() {
        let clock = sampleView().clockView
        clock.moveUp(nil)
        clock.toggleDayPeriod()
        let model = clock.model
        let full = ClockFace(
            date: model.date, showsSeconds: model.showsSeconds, calendar: model.calendar, locale: model.locale,
            timeZone: model.calendar.timeZone)

        #expect(clock.face == full)
    }

    @Test func aChangeBuildsNothingForAssistiveTechnologyUntilAsked() {
        let month = sampleView().monthView
        _ = month.accessibilityChildren()
        #expect(!month.accessibilityIsStale)

        month.moveRight(nil)
        #expect(month.accessibilityIsStale)

        let selected = (month.accessibilityChildren() as? [NSAccessibilityElement])?.filter {
            $0.isAccessibilitySelected()
        }
        #expect(selected?.first?.accessibilityLabel() == "Friday, December 18, 2026")
    }

    @Test func oneChangeTellsItsOwnerOnce() {
        let view = sampleView()
        var calls = 0
        view.onChange = { _, _ in calls += 1 }

        view.monthView.moveDown(nil)

        #expect(calls == 1)
    }
}

/// The time of a change and its redraw, against the native control measured in the same run.
/// It reads a clock, so it runs only by `make speed`, which sets `MDP_PERF_TESTS`.
@Suite(.serialized, .enabled(if: ProcessInfo.processInfo.environment["MDP_PERF_TESTS"] != nil))
struct SpeedTests {
    private static let rounds = 300
    /// docs/product.md, "Speed".
    private static let allowedFactor = 1.5
    private static let secondsPerDay: TimeInterval = 86400

    private static func meanTime(of view: NSView, change: (Int) -> Void) throws -> Duration {
        let bitmap = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
        let elapsed = ContinuousClock().measure {
            for round in 0..<rounds {
                change(round)
                view.cacheDisplay(in: view.bounds, to: bitmap)
            }
        }
        return elapsed / rounds
    }

    /// The native control with a date and a time, changed and redrawn the same way: the graphical
    /// style for the month and the clock, a text style for the field.
    private static func nativeTime(_ style: NSDatePicker.Style) throws -> Duration {
        let native = NSDatePicker(frame: .zero)
        native.datePickerStyle = style
        native.datePickerElements = [.yearMonthDay, .hourMinuteSecond]
        native.sizeToFit()
        let start = native.dateValue
        return try meanTime(of: native) { round in
            native.dateValue = start.addingTimeInterval(Double(round) * secondsPerDay)
        }
    }

    private static func expectAsFastAsNative(
        _ name: String, _ ours: Duration, style: NSDatePicker.Style = .clockAndCalendar
    ) throws {
        let native = try nativeTime(style)
        FileHandle.standardError.write(Data("speed: \(name): \(ours), native: \(native)\n".utf8))
        #expect(ours < native * allowedFactor)
    }

    @Test func movingTheSelectionByKey() throws {
        let view = sampleView()
        try Self.expectAsFastAsNative("one day by key", Self.meanTime(of: view) { _ in view.monthView.moveRight(nil) })
    }

    @Test func draggingARange() throws {
        let view = sampleView(range: true)
        view.monthView.press(dayAt: 8)
        let days = 20
        try Self.expectAsFastAsNative(
            "one step of a range drag",
            Self.meanTime(of: view) { round in view.monthView.drag(toDayAt: 8 + round % days) })
    }

    @Test func changingTheMonth() throws {
        let view = sampleView()
        try Self.expectAsFastAsNative(
            "one month change",
            Self.meanTime(of: view) { round in view.monthView.navigate(round.isMultiple(of: 2) ? .next : .previous) })
    }

    @Test func steppingTheFieldByKey() throws {
        let harness = FieldHarness()
        harness.field.select(.day)
        try Self.expectAsFastAsNative(
            "one key step in the field",
            Self.meanTime(of: harness.control) { _ in _ = harness.field.handle(.up) },
            style: .textFieldAndStepper)
    }

    @Test func draggingAClockHand() throws {
        let view = sampleView()
        view.clockView.activeHand = .minute
        try Self.expectAsFastAsNative(
            "one step of a hand drag",
            Self.meanTime(of: view) { round in
                let angle = Double(round) * PickerPrimitive.Turn.full / Double(Self.rounds)
                view.clockView.moveActiveHand(to: view.clockView.point(atAngle: angle, distance: ClockMetrics.radius))
            })
    }
}
