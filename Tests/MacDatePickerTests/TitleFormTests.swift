import MacDatePicker
import SwiftUI
import Testing

// Each kind of picker takes the three kinds of title `DatePicker` takes: a localized string key,
// a localized string resource and any string (#66). Each call below is compiled, so a form that
// is missing does not build. The function is nonisolated, as the initializers are (#53).

nonisolated private func eachTitleForm() -> [Any] {
    let now = Date.now
    let optional = Binding<Date?>.constant(nil)
    let week = Binding.constant(DateComponents())
    let seconds = Binding.constant(TimeInterval(60))
    let length = Binding.constant(Duration.seconds(60))
    let days = Binding.constant(Set<DateComponents>())
    let resource = LocalizedStringResource("Start")
    let word = String("Start")
    let substring = word.dropLast()
    return [
        // A date that can be absent.
        MacDatePicker("Start", selection: optional), MacDatePicker(resource, selection: optional),
        MacDatePicker(word, selection: optional), MacDatePicker("Start", selection: optional, in: now...),
        MacDatePicker(resource, selection: optional, in: now...), MacDatePicker(word, selection: optional, in: ...now),
        // A week.
        MacDatePicker("Week", weekOfYear: week), MacDatePicker(resource, weekOfYear: week),
        MacDatePicker(substring, weekOfYear: week), MacDatePicker("Week", weekOfYear: week, in: now...),
        MacDatePicker(resource, weekOfYear: week, in: now...), MacDatePicker(word, weekOfYear: week, in: now...now),
        // A length of time, in seconds and as a `Duration`.
        MacDatePicker("Length", duration: seconds), MacDatePicker(resource, duration: seconds),
        MacDatePicker(word, duration: seconds, maxDuration: 3_600), MacDatePicker("Length", duration: length),
        MacDatePicker(resource, duration: length), MacDatePicker(word, duration: length, maxDuration: .seconds(60)),
        // Several days, with each range `MultiDatePicker` takes.
        MacMultiDatePicker("Days", selection: days), MacMultiDatePicker(resource, selection: days),
        MacMultiDatePicker(word, selection: days), MacMultiDatePicker("Days", selection: days, in: now..<now),
        MacMultiDatePicker(resource, selection: days, in: now...),
        MacMultiDatePicker(resource, selection: days, in: ..<now),
        MacMultiDatePicker(word, selection: days, in: now...),
    ]
}

@Suite struct TitleFormTests {
    @Test func eachKindOfPickerTakesEachKindOfTitle() {
        #expect(eachTitleForm().count == 25)
    }
}
