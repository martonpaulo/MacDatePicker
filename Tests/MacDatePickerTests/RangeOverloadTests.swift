import Foundation
import SwiftUI
import Testing

@testable import MacDatePicker

/// `MacDatePicker` takes the three range types `DatePicker` takes, `MacMultiDatePicker` the three
/// `MultiDatePicker` takes, each by its own overload, and the package adds no public member to
/// Swift's range types ([#99](https://github.com/martonpaulo/MacDatePicker/issues/99)).
@Suite struct RangeOverloadTests {
    private static let start = Date(timeIntervalSinceReferenceDate: 820_000_000)
    private static let end = start.addingTimeInterval(86_400)

    private static func limits(_ picker: MacDatePicker<Text>) -> [Date?] {
        [picker.configuration.minimumDate, picker.configuration.maximumDate]
    }

    /// Every title form of every kind of date, with one range.
    private static func pickers(
        date: (Binding<Date>, LocalizedStringResource, String) -> [MacDatePicker<Text>],
        optional: (Binding<Date?>, LocalizedStringResource, String) -> [MacDatePicker<Text>],
        week: (Binding<DateComponents>, LocalizedStringResource, String) -> [MacDatePicker<Text>]
    ) -> [[Date?]] {
        let resource = LocalizedStringResource("Start")
        let word = String("Start")
        let all =
            date(.constant(start), resource, word) + optional(.constant(nil), resource, word)
            + week(.constant(DateComponents()), resource, word)
        return all.map(limits)
    }

    @Test func aClosedRangeGivesBothLimits() {
        let (start, end) = (Self.start, Self.end)
        let found = Self.pickers(
            date: { date, resource, word in
                [
                    MacDatePicker(selection: date, in: start...end) { Text(word) },
                    MacDatePicker("Start", selection: date, in: start...end),
                    MacDatePicker(resource, selection: date, in: start...end),
                    MacDatePicker(word, selection: date, in: start...end),
                ]
            },
            optional: { optional, resource, word in
                [
                    MacDatePicker(selection: optional, in: start...end) { Text(word) },
                    MacDatePicker("Start", selection: optional, in: start...end),
                    MacDatePicker(resource, selection: optional, in: start...end),
                    MacDatePicker(word, selection: optional, in: start...end),
                ]
            },
            week: { week, resource, word in
                [
                    MacDatePicker(weekOfYear: week, in: start...end) { Text(word) },
                    MacDatePicker("Week", weekOfYear: week, in: start...end),
                    MacDatePicker(resource, weekOfYear: week, in: start...end),
                    MacDatePicker(word, weekOfYear: week, in: start...end),
                ]
            })

        #expect(found.count == 12)
        #expect(found.allSatisfy { $0 == [start, end] })
    }

    @Test func aRangeFromAStartGivesTheEarliestDateAlone() {
        let start = Self.start
        let found = Self.pickers(
            date: { date, resource, word in
                [
                    MacDatePicker(selection: date, in: start...) { Text(word) },
                    MacDatePicker("Start", selection: date, in: start...),
                    MacDatePicker(resource, selection: date, in: start...),
                    MacDatePicker(word, selection: date, in: start...),
                ]
            },
            optional: { optional, resource, word in
                [
                    MacDatePicker(selection: optional, in: start...) { Text(word) },
                    MacDatePicker("Start", selection: optional, in: start...),
                    MacDatePicker(resource, selection: optional, in: start...),
                    MacDatePicker(word, selection: optional, in: start...),
                ]
            },
            week: { week, resource, word in
                [
                    MacDatePicker(weekOfYear: week, in: start...) { Text(word) },
                    MacDatePicker("Week", weekOfYear: week, in: start...),
                    MacDatePicker(resource, weekOfYear: week, in: start...),
                    MacDatePicker(word, weekOfYear: week, in: start...),
                ]
            })

        #expect(found.count == 12)
        #expect(found.allSatisfy { $0 == [start, nil] })
    }

    @Test func aRangeThroughAnEndGivesTheLatestDateAlone() {
        let end = Self.end
        let found = Self.pickers(
            date: { date, resource, word in
                [
                    MacDatePicker(selection: date, in: ...end) { Text(word) },
                    MacDatePicker("Start", selection: date, in: ...end),
                    MacDatePicker(resource, selection: date, in: ...end),
                    MacDatePicker(word, selection: date, in: ...end),
                ]
            },
            optional: { optional, resource, word in
                [
                    MacDatePicker(selection: optional, in: ...end) { Text(word) },
                    MacDatePicker("Start", selection: optional, in: ...end),
                    MacDatePicker(resource, selection: optional, in: ...end),
                    MacDatePicker(word, selection: optional, in: ...end),
                ]
            },
            week: { week, resource, word in
                [
                    MacDatePicker(weekOfYear: week, in: ...end) { Text(word) },
                    MacDatePicker("Week", weekOfYear: week, in: ...end),
                    MacDatePicker(resource, weekOfYear: week, in: ...end),
                    MacDatePicker(word, weekOfYear: week, in: ...end),
                ]
            })

        #expect(found.count == 12)
        #expect(found.allSatisfy { $0 == [nil, end] })
    }

    @Test func theMultiDatePickerTakesEachRangeOfMultiDatePickerInEveryTitleForm() {
        let days = Binding.constant(Set<DateComponents>())
        let (start, end) = (Self.start, Self.end)
        let resource = LocalizedStringResource("Days")
        let word = String("Days")
        let pickers = [
            MacMultiDatePicker(selection: days, in: start..<end) { Text(word) },
            MacMultiDatePicker(selection: days, in: start...) { Text(word) },
            MacMultiDatePicker(selection: days, in: ..<end) { Text(word) },
            MacMultiDatePicker("Days", selection: days, in: start..<end),
            MacMultiDatePicker("Days", selection: days, in: ..<end),
            MacMultiDatePicker(resource, selection: days, in: start..<end),
            MacMultiDatePicker(word, selection: days, in: ..<end),
        ]

        #expect(pickers.count == 7)
    }

    /// The package's public API adds no member to Swift's range types and declares no public
    /// range protocol: a public conformance would add `datePickerLimits` to every app's ranges.
    @Test func noRangeTypeOfSwiftGainsAPublicMember() throws {
        let sources = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/MacDatePicker")
        let opening = /^(nonisolated )?(public )?extension (ClosedRange|Range|PartialRange\w+)\b/
        var found: [String] = []
        let files = FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil)
        for case let file as URL in try #require(files) where file.pathExtension == "swift" {
            var inRangeExtension = false
            let text = try String(contentsOf: file, encoding: .utf8)
            for (number, line) in text.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
                if line.firstMatch(of: opening) != nil { inRangeExtension = true }
                let place = "\(file.lastPathComponent):\(number + 1)"
                if inRangeExtension && line.contains("public ") { found.append(place) }
                if line.contains("public protocol MacDatePickerRange") { found.append(place) }
                if line == "}" { inRangeExtension = false }
            }
        }

        #expect(found.isEmpty, "a public member on a range type: \(found)")
    }
}
