import AppKit
import SwiftUI
import Testing

@testable import MacDatePicker

/// The selected segment of the field, read and set by code: an extension that neither native
/// control has.
@Suite struct SelectedElementTests {
    private typealias Harness = FieldHarness

    /// A harness whose field has the focus in a window that is never shown, and marks its
    /// selection there.
    private static func focused(
        _ elements: NSDatePicker.ElementFlags = [.yearMonthDay, .hourMinuteSecond], locale: String = "en_US"
    ) -> (Harness, NSWindow) {
        let harness = Harness(elements, locale: locale)
        let window = Offscreen.window(holding: harness.control)
        window.makeFirstResponder(harness.control)
        harness.field.marksSelectionWithoutKeyWindow = true
        return (harness, window)
    }

    /// The elements the person selected, as the app was told.
    private static func told(by control: MacDatePickerControl) -> () -> [MacDatePickerElement] {
        final class Record { var elements: [MacDatePickerElement] = [] }
        let record = Record()
        control.selectedElementDidChange = { record.elements.append($0) }
        return { record.elements }
    }

    /// Whether the field draws the accent colour inside the rectangle of a segment: at its top,
    /// in the middle, where no letter reaches.
    private static func isMarked(_ part: DateFieldPart, in harness: Harness) throws -> Bool {
        let field = harness.field
        let bitmap = try #require(field.bitmapImageRepForCachingDisplay(in: field.bounds))
        field.cacheDisplay(in: field.bounds, to: bitmap)
        let rect = try #require(field.rect(of: part))
        let scale = CGFloat(bitmap.pixelsWide) / field.bounds.width
        let colour = try #require(
            bitmap.colorAt(x: Int(rect.midX * scale), y: Int((rect.minY + 1) * scale))?.usingColorSpace(.sRGB))
        let accent = try #require(NSColor.controlAccentColor.usingColorSpace(.sRGB))
        let distance =
            abs(colour.redComponent - accent.redComponent) + abs(colour.greenComponent - accent.greenComponent)
            + abs(colour.blueComponent - accent.blueComponent)
        return distance < 0.2
    }

    // MARK: Set by code

    @Test func theFirstSegmentIsSelectedUntilAnotherIs() {
        let harness = Harness()
        #expect(harness.control.selectedElement == .month)
        #expect(Harness(.hourMinute).control.selectedElement == .hour)
        #expect(Harness(locale: "en_GB").control.selectedElement == .day)
    }

    @Test func settingEachSegmentSelectsItAndDrawsItSelected() throws {
        let (harness, window) = Self.focused()
        let told = Self.told(by: harness.control)
        let shown: [MacDatePickerElement] = [.month, .day, .year, .hour, .minute, .second, .dayPeriod]
        #expect(harness.field.segments.fields.compactMap(MacDatePickerElement.init) == shown)

        for element in shown.reversed() {
            harness.control.selectedElement = element

            #expect(harness.control.selectedElement == element)
            #expect(harness.field.selectedPart == element.part)
            for other in shown {
                #expect(try Self.isMarked(other.part, in: harness) == (other == element), "\(element) \(other)")
            }
        }
        // Code selected every segment: the app is told nothing and no action is sent.
        #expect(told().isEmpty && harness.receiver.actions == 0)

        harness.control.selectedElement = .minute
        try Snapshot.write(harness.control, named: "field-selected-element-minute")
        try Snapshot.write(harness.control, named: "field-selected-element-minute-dark", dark: true)
        window.makeFirstResponder(nil)
        #expect(try !Self.isMarked(.minute, in: harness))
        #expect(harness.control.selectedElement == .minute)
    }

    @Test func aFormOpensReadyToTypeTheDay() {
        let harness = Harness(.yearMonthDay)
        let window = Offscreen.window(holding: harness.control)

        harness.control.selectedElement = .day
        #expect(window.makeFirstResponder(harness.control))
        #expect(window.firstResponder === harness.field)
        harness.type("5")
        harness.time.fire()

        #expect(harness.control.dateValue == Harness.date(2026, 12, 5))
    }

    @Test func aSegmentTheFieldDoesNotShowIsRefused() {
        let harness = Harness(.yearMonthDay)
        harness.control.selectedElement = .year

        for absent in [MacDatePickerElement.hour, .minute, .second, .dayPeriod, .era, .weekday] {
            harness.control.selectedElement = absent
            #expect(harness.control.selectedElement == .year)
        }
        harness.control.selectedElement = nil
        #expect(harness.control.selectedElement == .year)

        // The weekday is a segment once the format shows it.
        harness.control.fieldFormat = MacDatePickerFieldFormat(weekday: .wide)
        harness.control.selectedElement = .weekday
        #expect(harness.control.selectedElement == .weekday)
    }

    @Test func theGraphicalStyleHasNoSegment() {
        let harness = Harness()
        harness.control.selectedElement = .day
        harness.control.datePickerStyle = .clockAndCalendar

        #expect(harness.control.selectedElement == nil)
        harness.control.selectedElement = .year
        #expect(harness.control.selectedElement == nil)

        harness.control.datePickerStyle = .textField
        #expect(harness.control.selectedElement == .day)
    }

    // MARK: Read after the person

    @Test func readingFollowsTheKeysAndThePointer() throws {
        let (harness, _) = Self.focused()
        let told = Self.told(by: harness.control)

        harness.press(.right)
        #expect(harness.control.selectedElement == .day)
        harness.press(.tab)
        #expect(harness.control.selectedElement == .year)
        harness.press(.left, .left, .left)
        #expect(harness.control.selectedElement == .dayPeriod)

        let minute = try #require(harness.field.rect(of: .minute))
        harness.field.press(at: CGPoint(x: minute.midX, y: minute.midY))
        #expect(harness.control.selectedElement == .minute)
        // A press on the selected segment is no change.
        harness.field.press(at: CGPoint(x: minute.midX, y: minute.midY))

        #expect(told() == [.day, .year, .day, .month, .dayPeriod, .minute])
        #expect(harness.receiver.actions == 0)
    }

    @Test func theOrderIsTheReadingOrderInARightToLeftLocale() throws {
        let (harness, _) = Self.focused(.yearMonthDay, locale: "he_IL")
        let reading = harness.field.segments.fields.compactMap(MacDatePickerElement.init)
        let drawn = harness.field.drawnParts.compactMap(MacDatePickerElement.init)
        #expect(harness.field.segments.isRightToLeft && reading.count == 3)
        #expect(harness.control.selectedElement == reading.first)

        for element in reading {
            harness.control.selectedElement = element
            #expect(harness.control.selectedElement == element)
            #expect(try Self.isMarked(element.part, in: harness))
        }
        // Tab follows the reading order, and the arrows follow the order on the screen.
        harness.control.selectedElement = reading.first
        harness.press(.tab)
        #expect(harness.control.selectedElement == reading[1])
        harness.control.selectedElement = drawn.first
        harness.press(.right)
        #expect(harness.control.selectedElement == drawn[1])
        try Snapshot.write(harness.control, named: "field-selected-element-right-to-left")
    }

    // MARK: Observing

    /// What an observer was told. The observer's closure runs outside the main actor's checks.
    nonisolated private final class Observer: @unchecked Sendable {
        var values: [Int?] = []
    }

    @Test func anObserverIsToldOnceForEachChangeOfTheSegment() {
        let harness = Harness()
        let observer = Observer()
        let key = "selectedElement"
        let observation = harness.control.observe(\.selectedElementValue, options: .new) { _, change in
            observer.values.append(change.newValue??.intValue)
        }
        defer { observation.invalidate() }
        func raw(_ element: MacDatePickerElement) -> Int? { element.rawValue }

        harness.control.selectedElement = .second
        harness.control.selectedElement = .second
        harness.press(.left)
        #expect(observer.values == [raw(.second), raw(.minute)])

        // The field no longer shows the minute, so the first segment is the selected one.
        harness.control.datePickerElements = .yearMonthDay
        #expect(observer.values.last == raw(.month) && observer.values.count == 3)
        harness.control.datePickerStyle = .clockAndCalendar
        #expect(observer.values.count == 4 && observer.values.last == Int?.none)
        #expect(harness.control.value(forKey: key) == nil)

        harness.control.datePickerStyle = .textField
        harness.control.setValue(MacDatePickerElement.year.rawValue, forKey: key)
        #expect(harness.control.selectedElement == .year && observer.values.count == 6)
    }

    // MARK: Accessibility

    @Test func assistiveTechnologyReportsTheSameSegment() throws {
        let harness = Harness()
        let told = Self.told(by: harness.control)
        func selected() -> [NSAccessibilityElement] {
            harness.field.accessibilitySelectedChildren() as? [NSAccessibilityElement] ?? []
        }

        harness.control.selectedElement = .hour
        #expect(selected().count == 1 && selected().first?.accessibilityValue() as? String == "3")

        // A step by assistive technology selects its segment, as the person's own change.
        let children = harness.field.accessibilityChildren() as? [NSAccessibilityElement] ?? []
        let year = try #require(children.first { $0.accessibilityValue() as? String == "2026" })
        #expect(year.accessibilityPerformIncrement())
        #expect(harness.control.selectedElement == .year && told() == [.year])
        #expect(selected().first?.accessibilityValue() as? String == "2027")
    }

    // MARK: SwiftUI

    @Test func theBindingSelectsASegmentAndFollowsThePerson() throws {
        final class Box { var element: MacDatePickerElement? = .year }
        let box = Box()
        let binding = Binding(get: { box.element }, set: { box.element = $0 })
        let picker = MacDatePicker("Start", selection: .constant(Harness.date(2026, 12, 17)))
            .macDatePickerSelectedElement(binding)
            .environment(\.locale, Locale(identifier: "en_US"))

        let control = try Offscreen.control(hosting: picker)
        #expect(control.selectedElement == .year)

        _ = control.field.handle(.left)
        #expect(box.element == .day)

        // A segment the field does not show changes nothing, and neither does a view without
        // the modifier, which stops the writes.
        var extensions = MacDatePickerExtensions()
        extensions.selectedElement = .constant(.era)
        extensions.apply(to: control)
        #expect(control.selectedElement == .day)
        MacDatePickerExtensions().apply(to: control)
        _ = control.field.handle(.left)
        #expect(control.selectedElement == .month && box.element == .day)
    }
}
