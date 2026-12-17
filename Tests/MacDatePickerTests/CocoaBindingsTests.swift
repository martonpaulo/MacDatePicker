import AppKit
import Testing

@testable import MacDatePicker

/// Cocoa bindings and key-value observing, as `NSDatePicker` has them: a model bound to the
/// control stays equal to it in both directions, and an observer is told once for each change.
@Suite struct CocoaBindingsTests {
    private typealias Harness = FieldHarness

    /// What an app binds a date picker to. It counts each date it is given, by a test or by the
    /// control.
    private final class Model: NSObject {
        @objc dynamic var date: Date? = Harness.date(2026, 12, 17) {
            didSet { writes += 1 }
        }
        @objc dynamic var earliest: Date?
        @objc dynamic var latest: Date?
        @objc dynamic var isOn = true
        @objc dynamic var colour: NSColor? = .systemRed
        @objc dynamic var font: NSFont? = .systemFont(ofSize: 20)
        var writes = 0
    }

    /// What an observer was told. The observer's closure runs outside the main actor's checks.
    nonisolated private final class Record: @unchecked Sendable {
        var count = 0
        var dates: [Date?] = []
    }

    @Test func theControlExposesEveryBindingOfTheNativeOne() {
        let native = Set(NSDatePicker().exposedBindings)
        let ours = MacDatePickerControl(frame: .zero).exposedBindings

        #expect(native.subtracting(ours).isEmpty, "\(native.subtracting(ours).map(\.rawValue).sorted())")
        #expect(native.contains(.value) && native.contains(.minValue) && native.contains(.textColor))
        #expect(Set(ours).count == ours.count)
    }

    @Test func aChangeOfTheModelUpdatesTheControl() {
        let harness = Harness()
        let model = Model()
        model.date = Harness.date(2026, 12, 1)

        harness.control.bind(.value, to: model, withKeyPath: #keyPath(Model.date), options: nil)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 1))

        model.date = Harness.date(2026, 12, 5)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 5))
        #expect(harness.text(of: .day) == "05")
        // Only the test wrote the model, twice: the control writes nothing back.
        #expect(harness.receiver.actions == 0 && model.writes == 2)

        harness.control.unbind(.value)
        model.date = Harness.date(2026, 12, 9)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 5))
    }

    @Test func aChangeByThePersonUpdatesTheModelOnceAndAChangeByCodeDoesNot() {
        let harness = Harness()
        let model = Model()
        harness.control.bind(.value, to: model, withKeyPath: #keyPath(Model.date), options: nil)

        harness.field.select(.day)
        harness.press(.up)
        #expect(model.date == Harness.date(2026, 12, 18))
        #expect(model.writes == 1 && harness.receiver.actions == 1)

        // A value set by code stays in the control, as natively.
        harness.control.dateValue = Harness.date(2026, 12, 25)
        #expect(model.date == Harness.date(2026, 12, 18) && model.writes == 1)
    }

    @Test func aModelWithoutADateKeepsTheDateOrGivesTheNullPlaceholder() {
        let plain = Harness()
        let withPlaceholder = Harness()
        let model = Model()
        plain.control.bind(.value, to: model, withKeyPath: #keyPath(Model.date), options: nil)
        withPlaceholder.control.bind(
            .value, to: model, withKeyPath: #keyPath(Model.date),
            options: [.nullPlaceholder: Harness.date(2026, 12, 31)])

        model.date = nil

        #expect(plain.control.dateValue == Harness.date(2026, 12, 17))
        #expect(withPlaceholder.control.dateValue == Harness.date(2026, 12, 31))
    }

    @Test func theOptionalDateBindsToNoDateInBothDirections() {
        let harness = Harness(.yearMonthDay)
        harness.control.selectionKind = .optionalDate
        let model = Model()
        harness.control.bind(.value, to: model, withKeyPath: #keyPath(Model.date), options: nil)

        model.date = nil
        #expect(harness.control.selectedDate == nil && harness.text == "--/--/----")

        model.date = Harness.date(2026, 12, 3)
        #expect(harness.control.selectedDate == Harness.date(2026, 12, 3))
        model.writes = 0
        #expect(harness.press(.forwardDelete))
        #expect(model.date == nil && model.writes == 1)
    }

    @Test func theLimitsTheStateAndTheLookAreBound() {
        let harness = Harness()
        let model = Model()
        let control = harness.control
        control.bind(.minValue, to: model, withKeyPath: #keyPath(Model.earliest), options: nil)
        control.bind(.maxValue, to: model, withKeyPath: #keyPath(Model.latest), options: nil)
        control.bind(.enabled, to: model, withKeyPath: #keyPath(Model.isOn), options: nil)
        control.bind(.textColor, to: model, withKeyPath: #keyPath(Model.colour), options: nil)
        control.bind(.font, to: model, withKeyPath: #keyPath(Model.font), options: nil)
        #expect(control.minDate == nil && control.maxDate == nil && control.isEnabled)
        #expect(control.textColor == .systemRed && control.font == .systemFont(ofSize: 20))

        model.earliest = Harness.date(2026, 12, 20)
        #expect(control.minDate == Harness.date(2026, 12, 20) && control.dateValue == Harness.date(2026, 12, 20))
        model.earliest = nil
        model.latest = Harness.date(2026, 12, 10)
        #expect(control.maxDate == Harness.date(2026, 12, 10) && control.dateValue == Harness.date(2026, 12, 10))
        model.isOn = false
        #expect(!control.isEnabled && !harness.field.isEnabled)
    }

    // MARK: Key-value observing

    /// Counts what an observer of one key path is told.
    private static func count<Value>(
        _ keyPath: KeyPath<MacDatePickerControl, Value>, of control: MacDatePickerControl
    ) -> (NSKeyValueObservation, () -> Int) {
        let record = Record()
        let observation = control.observe(keyPath) { _, _ in record.count += 1 }
        return (observation, { record.count })
    }

    @Test func anObserverOfTheDateIsToldOnceForEachChange() {
        let harness = Harness()
        let (observation, changes) = Self.count(\.dateValue, of: harness.control)
        defer { observation.invalidate() }

        harness.control.dateValue = Harness.date(2026, 12, 20)
        #expect(changes() == 1)
        // The same date again is no change.
        harness.control.dateValue = Harness.date(2026, 12, 20)
        #expect(changes() == 1)

        harness.field.select(.day)
        harness.press(.up)
        #expect(changes() == 2)
        harness.type("5", into: .day)
        harness.time.fire()
        #expect(changes() == 3 && harness.control.dateValue == Harness.date(2026, 12, 5))

        // A limit that moves the date tells the observer of the date too.
        harness.control.minDate = Harness.date(2026, 12, 10)
        #expect(changes() == 4)
    }

    @Test func theObserverReadsTheNewDateAndTheOldOne() {
        let harness = Harness()
        let record = Record()
        let observation = harness.control.observe(\.dateValue, options: [.old, .new]) { _, change in
            record.dates = [change.oldValue, change.newValue]
        }
        defer { observation.invalidate() }

        harness.control.dateValue = Harness.date(2026, 12, 20)

        #expect(record.dates == [Harness.date(2026, 12, 17), Harness.date(2026, 12, 20)])
    }

    @Test func theIntervalAndTheLimitsAreObserved() {
        let harness = Harness()
        harness.control.datePickerMode = .range
        let (interval, intervals) = Self.count(\.timeInterval, of: harness.control)
        let (earliest, earliestChanges) = Self.count(\.minDate, of: harness.control)
        let (latest, latestChanges) = Self.count(\.maxDate, of: harness.control)
        let (date, dates) = Self.count(\.dateValue, of: harness.control)
        defer { for observation in [interval, earliest, latest, date] { observation.invalidate() } }

        harness.control.timeInterval = 86400
        #expect(intervals() == 1 && dates() == 0)
        harness.control.minDate = Harness.date(2026, 12, 1)
        harness.control.maxDate = Harness.date(2026, 12, 31)
        #expect(earliestChanges() == 1 && latestChanges() == 1 && dates() == 0)

        // Outside range mode the interval is zero.
        harness.control.datePickerMode = .single
        #expect(intervals() == 2 && harness.control.timeInterval == 0)
    }

    /// The value read moves when the minute interval or the rounding changes, though the date
    /// that was set stays: the observer is told once, and not for a change that moves nothing (#62).
    @Test func anObserverOfTheDateIsToldWhenTheValueReadMoves() {
        let harness = Harness()
        harness.control.minuteInterval = 15
        harness.control.dateValue = Harness.date(2026, 12, 17, 10, 7, 0)
        let record = Record()
        let observation = harness.control.observe(\.dateValue, options: [.old, .new]) { _, change in
            record.count += 1
            record.dates = [change.oldValue, change.newValue]
        }
        defer { observation.invalidate() }

        harness.control.minuteInterval = 1
        #expect(record.count == 1)
        #expect(record.dates == [Harness.date(2026, 12, 17, 10, 0, 0), Harness.date(2026, 12, 17, 10, 7, 0)])

        // The same interval again, a colour, or the rounding while it rounds nothing: no change.
        harness.control.minuteInterval = 1
        harness.control.drawsBackground = true
        harness.control.roundsToMinuteInterval = false
        harness.control.minuteInterval = 15
        #expect(record.count == 1 && harness.control.dateValue == Harness.date(2026, 12, 17, 10, 7, 0))

        harness.control.roundsToMinuteInterval = true
        #expect(record.count == 2 && harness.control.dateValue == Harness.date(2026, 12, 17, 10, 0, 0))
    }

    /// The interval of a range reads 0 in every kind but `native`, and its observer is told when
    /// the kind changes what it reads (#62).
    @Test func theIntervalReadsZeroInEveryKindButNative() {
        let harness = Harness()
        harness.control.datePickerMode = .range
        harness.control.timeInterval = 259_200
        let (observation, intervals) = Self.count(\.timeInterval, of: harness.control)
        defer { observation.invalidate() }

        for kind in [MacDatePickerSelectionKind.weekOfYear, .multipleDates, .optionalDate, .duration] {
            harness.control.selectionKind = kind
            #expect(harness.control.timeInterval == 0, "\(kind)")
        }
        #expect(intervals() == 1)

        harness.control.selectionKind = .native
        #expect(harness.control.timeInterval == 259_200 && intervals() == 2)
    }

    @Test func aDragInTheMonthTellsTheObserverOncePerDay() throws {
        let control = MacDatePickerControl(frame: .zero)
        control.datePickerStyle = .clockAndCalendar
        control.calendar = Harness().calendar
        control.dateValue = Harness.date(2026, 12, 17)
        let (observation, changes) = Self.count(\.dateValue, of: control)
        defer { observation.invalidate() }
        let month = control.graphical.monthView

        let index = try #require(month.grid.days.firstIndex { $0.label == "10" && $0.isInDisplayedMonth })
        month.press(dayAt: index)
        month.press(dayAt: index)

        #expect(changes() == 1 && control.dateValue == Harness.date(2026, 12, 10))
    }
}
