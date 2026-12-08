import AppKit
import MacDatePicker
import SwiftUI
import Testing

// A client of the package outside the main actor, as an app's model or a background task (#53).
// This test target defaults to the main actor, so each function here opts out with `nonisolated`
// and is compiled as code with the nonisolated default: a public value type or a `MacDatePicker`
// initializer that is main-actor isolated does not build here, as it would not for that client.

/// Builds, compares and stores each public value type, and gives how many values each set kept.
nonisolated private func valueTypesOutsideTheMainActor() -> [Int] {
    let format = MacDatePickerFieldFormat(leadingZeros: true, weekday: .wide, hourCycle: .twentyFourHour)
    let formats: Set = [format, MacDatePickerFieldFormat()]
    let kinds: Set<MacDatePickerSelectionKind> = [.native, .optionalDate, .multipleDates, .weekOfYear, .duration]
    let elements = Set(MacDatePickerElement.allCases)
    let hourCycles: Set<MacDatePickerFieldFormat.HourCycle> = [.twelveHour, .twentyFourHour]
    let weekdays: Set<MacDatePickerFieldFormat.Weekday> = [.abbreviated, .wide]
    let marks = [MacDatePickerMark.dot(size: .small), .image(NSImage(), size: .large)]
    let sizes = [MacDatePickerMark.Size.small, .medium, .large]
    return [formats.count, kinds.count, elements.count, hourCycles.count, weekdays.count, marks.count, sizes.count]
}

/// Reads the limits of each range `MacDatePicker` takes.
nonisolated private func rangesOutsideTheMainActor(_ now: Date) -> [Date?] {
    [
        (now...now).datePickerLimits.earliest, (now...).datePickerLimits.earliest,
        (...now).datePickerLimits.latest, (now..<now.addingTimeInterval(1)).datePickerLimits.latest,
        (..<now).datePickerLimits.latest,
    ]
}

/// Calls each initializer of `MacDatePicker` and `MacMultiDatePicker`, and each style's.
nonisolated private func pickersOutsideTheMainActor() -> [Any] {
    let now = Date.now
    let date = Binding.constant(now)
    let optional = Binding<Date?>.constant(nil)
    let week = Binding.constant(DateComponents())
    let seconds = Binding.constant(TimeInterval(60))
    let length = Binding.constant(Duration.seconds(60))
    let days = Binding.constant(Set<DateComponents>())
    let resource = LocalizedStringResource("Start")
    let word = String("Start")
    let label = { Text(verbatim: word) }
    return [
        MacDatePicker(resource, selection: date), MacDatePicker("Start", selection: date),
        MacDatePicker(word, selection: date), MacDatePicker(resource, selection: date, in: now...),
        MacDatePicker("Start", selection: date, in: ...now), MacDatePicker(word, selection: date, in: now...now),
        MacDatePicker(selection: date, label: label), MacDatePicker(selection: date, in: now..., label: label),
        MacDatePicker(selection: optional, label: label), MacDatePicker(selection: optional, in: now..., label: label),
        MacDatePicker("Start", selection: optional), MacDatePicker("Start", selection: optional, in: now...),
        MacDatePicker(weekOfYear: week, label: label), MacDatePicker(weekOfYear: week, in: now..., label: label),
        MacDatePicker("Start", weekOfYear: week), MacDatePicker("Start", weekOfYear: week, in: now...),
        MacDatePicker(duration: seconds, label: label), MacDatePicker(duration: length, label: label),
        MacDatePicker("Length", duration: seconds), MacDatePicker("Length", duration: length),
        MacMultiDatePicker(selection: days, label: label),
        MacMultiDatePicker(selection: days, in: now..., label: label),
        MacMultiDatePicker("Days", selection: days), MacMultiDatePicker("Days", selection: days, in: now...),
        MacMultiDatePicker(word, selection: days), MacMultiDatePicker(word, selection: days, in: ..<now),
        MacDefaultDatePickerStyle(), MacFieldDatePickerStyle(), MacStepperFieldDatePickerStyle(),
        MacCompactDatePickerStyle(), MacGraphicalDatePickerStyle(),
    ]
}

@Suite struct NonisolatedClientTests {
    @Test func aClientOutsideTheMainActorBuildsComparesAndStoresEachValueType() async {
        let counts = await Task.detached { valueTypesOutsideTheMainActor() }.value
        #expect(counts == [2, 5, MacDatePickerElement.allCases.count, 2, 2, 2, 3])
    }

    @Test func aClientOutsideTheMainActorReadsTheLimitsOfEachRange() async {
        let now = Date(timeIntervalSinceReferenceDate: 0)
        let limits = await Task.detached { rangesOutsideTheMainActor(now) }.value
        #expect(limits.allSatisfy { $0 != nil })
    }

    @Test func aClientOutsideTheMainActorBuildsEachPicker() {
        #expect(pickersOutsideTheMainActor().count == 31)
    }
}
