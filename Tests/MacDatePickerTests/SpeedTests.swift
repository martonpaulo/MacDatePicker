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

    /// The mean time of a change and its redraw in one of our views and in the native control,
    /// changed and redrawn the same way: the graphical style for the month and the clock, a text
    /// style for the field. Each round times both, and the one timed first changes each round,
    /// so a slow moment of the machine falls on both (#146).
    private static func expectAsFastAsNative(
        _ name: String, _ view: NSView, style: NSDatePicker.Style = .clockAndCalendar, change: (Int) -> Void
    ) throws {
        let native = NSDatePicker(frame: .zero)
        native.datePickerStyle = style
        native.datePickerElements = [.yearMonthDay, .hourMinuteSecond]
        native.sizeToFit()
        let start = native.dateValue
        let ourBitmap = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
        let nativeBitmap = try #require(native.bitmapImageRepForCachingDisplay(in: native.bounds))
        let clock = ContinuousClock()
        var ours = Duration.zero
        var theirs = Duration.zero
        for round in 0..<rounds {
            for turn in 0..<2 {
                if (round + turn).isMultiple(of: 2) {
                    ours += clock.measure {
                        change(round)
                        view.cacheDisplay(in: view.bounds, to: ourBitmap)
                    }
                } else {
                    theirs += clock.measure {
                        native.dateValue = start.addingTimeInterval(Double(round) * secondsPerDay)
                        native.cacheDisplay(in: native.bounds, to: nativeBitmap)
                    }
                }
            }
        }
        FileHandle.standardError.write(Data("speed: \(name): \(ours / rounds), native: \(theirs / rounds)\n".utf8))
        #expect(ours < theirs * allowedFactor)
    }

    @Test func movingTheSelectionByKey() throws {
        let view = sampleView()
        try Self.expectAsFastAsNative("one day by key", view) { _ in view.monthView.moveRight(nil) }
    }

    @Test func draggingARange() throws {
        let view = sampleView(range: true)
        view.monthView.press(dayAt: 8)
        let days = 20
        try Self.expectAsFastAsNative("one step of a range drag", view) { round in
            view.monthView.drag(toDayAt: 8 + round % days)
        }
    }

    @Test func changingTheMonth() throws {
        let view = sampleView()
        try Self.expectAsFastAsNative("one month change", view) { round in
            view.monthView.navigate(round.isMultiple(of: 2) ? .next : .previous)
        }
    }

    @Test func steppingTheFieldByKey() throws {
        let harness = FieldHarness()
        harness.field.select(.day)
        try Self.expectAsFastAsNative("one key step in the field", harness.control, style: .textFieldAndStepper) { _ in
            _ = harness.field.handle(.up)
        }
    }

    /// A control in a text style also builds its graphical view at once. Making one takes at
    /// most the factor of making a native one in the same style, so the graphical view stays
    /// eager (#61). As the other rows, the two times are means of `rounds` rounds; each round
    /// makes one control of each kind, so a slow moment of the machine falls on both and not on
    /// the 1,000 of one kind, which made one sample read from 1.1 to 1.9 on one tree (#146).
    @Test func creatingAControlInATextStyle() throws {
        func ours() -> MacDatePickerControl {
            let control = MacDatePickerControl(frame: .zero)
            control.datePickerStyle = .textFieldAndStepper
            control.datePickerElements = [.yearMonthDay, .hourMinuteSecond]
            control.sizeToFit()
            return control
        }
        func native() -> NSDatePicker {
            let control = NSDatePicker(frame: .zero)
            control.datePickerStyle = .textFieldAndStepper
            control.datePickerElements = [.yearMonthDay, .hourMinuteSecond]
            control.sizeToFit()
            return control
        }
        // One of each first, so neither pays for loading its code and its formats.
        var made: [NSView] = [ours(), native()]
        made.reserveCapacity(Self.rounds * 2 + 2)
        let clock = ContinuousClock()
        var ourTime = Duration.zero
        var nativeTime = Duration.zero
        for round in 0..<Self.rounds {
            // The kind made first changes each round.
            for turn in 0..<2 {
                if (round + turn).isMultiple(of: 2) {
                    ourTime += clock.measure { made.append(ours()) }
                } else {
                    nativeTime += clock.measure { made.append(native()) }
                }
            }
        }
        let line =
            "speed: one control made in a text style: \(ourTime / Self.rounds), native: \(nativeTime / Self.rounds)"
        FileHandle.standardError.write(Data("\(line)\n".utf8))

        #expect(made.count == Self.rounds * 2 + 2)
        #expect(ourTime < nativeTime * Self.allowedFactor, "\(ourTime) against \(nativeTime)")
    }

    @Test func draggingAClockHand() throws {
        let view = sampleView()
        view.clockView.activeHand = .minute
        try Self.expectAsFastAsNative("one step of a hand drag", view) { round in
            let angle = Double(round) * ClockMetrics.fullTurn / Double(Self.rounds)
            view.clockView.moveActiveHand(to: view.clockView.point(atAngle: angle, distance: ClockMetrics.radius))
        }
    }
}
