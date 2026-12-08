import AppKit
import SwiftUI
import Testing

@testable import MacDatePicker

/// The `duration` kind: a length of time in hours, minutes and seconds, in the field of the text
/// styles (https://github.com/martonpaulo/MacDatePicker/issues/7).
@Suite struct DurationFieldTests {
    private typealias Harness = FieldHarness

    /// What an app binds a duration to.
    private final class Model: NSObject {
        @objc dynamic var seconds: NSNumber? = 60 {
            didSet { writes += 1 }
        }
        var writes = 0
    }

    nonisolated private final class Record: @unchecked Sendable {
        var count = 0
    }

    /// A control that shows 1:02:03.
    private static func harness(locale: String = "en_US", seconds: TimeInterval = 3_723) -> Harness {
        let harness = Harness(locale: locale)
        harness.control.selectionKind = .duration
        harness.control.duration = seconds
        harness.control.sizeToFit()
        harness.control.layoutSubtreeIfNeeded()
        harness.reset()
        return harness
    }

    /// The text of the field as it is drawn, with the digits that wait.
    private static func text(of harness: Harness) -> String {
        harness.field.source.segments.map(harness.field.text(of:)).joined()
    }

    @Test func withoutTheKindNothingChanges() {
        let harness = Harness()

        #expect(harness.control.duration == 0 && harness.control.maxDuration == 86_399)
        harness.control.duration = 90
        #expect(harness.control.duration == 90 && harness.receiver.actions == 0)
        #expect(harness.field.source.parts.contains(.day) && harness.control.objectValue is Date)
    }

    @Test func theFieldShowsHoursMinutesAndSecondsAndNoDate() {
        let harness = Self.harness()

        #expect(harness.field.source.parts == [.hour, .minute, .second])
        #expect(Self.text(of: harness) == "1:02:03")
        #expect(harness.control.selectedElement == .hour)
    }

    @Test(arguments: [NSDatePicker.Style.textField, .textFieldAndStepper, .clockAndCalendar])
    func everyStyleShowsTheFieldAndOnlyThePlainOneHidesTheStepper(style: NSDatePicker.Style) {
        let harness = Self.harness()
        harness.control.datePickerStyle = style

        #expect(!harness.field.isHidden && harness.control.graphical.isHidden)
        #expect(harness.control.stepper.isHidden == (style == .textField))
        #expect(harness.control.intrinsicContentSize.width >= harness.field.intrinsicContentSize.width)
    }

    @Test func theValueStaysInsideZeroAndTheMaximumOnAWholeSecond() {
        let harness = Self.harness()

        harness.control.duration = -5
        #expect(harness.control.duration == 0)
        harness.control.duration = 200_000
        #expect(harness.control.duration == 86_399)
        harness.control.duration = 59.9
        #expect(harness.control.duration == 59)
        harness.control.maxDuration = 100 * 3_600
        harness.control.duration = 99 * 3_600
        #expect(Self.text(of: harness) == "99:00:00")
        harness.control.maxDuration = 3_600
        #expect(harness.control.duration == 3_600 && harness.control.maxDuration == 3_600)
        harness.control.maxDuration = -.infinity
        #expect(harness.control.maxDuration == 86_399)
        #expect(harness.receiver.actions == 0)
    }

    @Test func aStepCarriesStopsAtTheLimitsAndSendsTheActionOncePerChange() {
        let harness = Self.harness(seconds: 59)

        harness.field.select(.second)
        harness.press(.up)
        #expect(harness.control.duration == 60 && harness.receiver.actions == 1)
        harness.control.stepper.onStep?(.down)
        #expect(harness.control.duration == 59 && harness.receiver.actions == 2)

        harness.control.duration = 0
        harness.press(.down)
        #expect(harness.control.duration == 0 && harness.receiver.actions == 2)
        harness.control.duration = 86_399
        harness.field.select(.hour)
        harness.press(.up)
        #expect(harness.control.duration == 86_399 && harness.receiver.actions == 2)
    }

    @Test func theMinutesFollowTheMinuteInterval() {
        let harness = Self.harness(seconds: 3_600 + 50 * 60 + 7)
        harness.control.minuteInterval = 15
        // The minutes move down to the interval and the seconds stay.
        #expect(harness.control.duration == 3_600 + 45 * 60 + 7)

        harness.field.select(.minute)
        harness.press(.up)
        #expect(Self.text(of: harness) == "2:00:07" && harness.receiver.actions == 1)
        harness.press(.down, .down)
        #expect(Self.text(of: harness) == "1:30:07")
    }

    @Test func typedDigitsFillAPartAndDeleteRemovesTheLast() {
        let harness = Self.harness()

        harness.type("4", into: .minute)
        // A digit that waits for the next changes nothing yet, as in the date field.
        #expect(Self.text(of: harness) == "1:4:03" && harness.receiver.actions == 0)
        harness.type("5")
        #expect(harness.control.duration == 3_600 + 45 * 60 + 3 && harness.receiver.actions == 1)
        #expect(harness.field.entry == nil)

        harness.field.select(.second)
        harness.press(.delete)
        #expect(Self.text(of: harness) == "1:45:0")
        harness.press(.confirm)
        #expect(harness.control.duration == 3_600 + 45 * 60)
        // A letter is not the field's, and nothing clears a duration.
        #expect(!harness.press(.character("p")))
        harness.press(.forwardDelete)
        #expect(harness.control.duration == 3_600 + 45 * 60)
    }

    /// A typed number too large for its part, as the native field keeps it: a digit that cannot
    /// start a larger value is final at once, and a second digit that makes no value is dropped
    /// (#39). Measured on `NSDatePicker`, macOS 27.2.
    @Test func digitsTooLargeForAPartKeepTheFirstAsTheNativeFieldDoes() {
        let harness = Self.harness(seconds: 3_600 + 45 * 60 + 3)

        harness.type("9", into: .hour)
        harness.type("9")
        #expect(Self.text(of: harness) == "9:45:03")

        harness.field.select(.minute)
        harness.type("7")
        harness.type("5")
        #expect(Self.text(of: harness) == "9:07:03")
        #expect(harness.control.duration == 9 * 3_600 + 7 * 60 + 3)
    }

    /// Step 25 of the screen round: digits typed inside the typing delay after a full part take
    /// no digit, so `7` and `5` right after `45` leave `45` (#39).
    @Test func digitsInsideTheDelayAfterAFullPartAreDropped() {
        let harness = Self.harness()

        harness.type("4", into: .minute)
        harness.type("5")
        harness.type("7")
        harness.type("5")

        #expect(Self.text(of: harness) == "1:45:03")
    }

    @Test func theArrowsAndTabMoveBetweenThePartsAndASeparatorGoesOn() {
        let harness = Self.harness()

        harness.press(.right)
        #expect(harness.control.selectedElement == .minute)
        harness.press(.left, .left)
        #expect(harness.control.selectedElement == .second)
        #expect(!harness.press(.tab))
        #expect(harness.press(.backTab) && harness.control.selectedElement == .minute)
        harness.field.select(.hour)
        harness.type(":")
        #expect(harness.control.selectedElement == .minute)
        #expect(!harness.press(.backTab, .backTab))
    }

    @Test func theSelectedElementIsReadSetAndToldAsInTheDateField() {
        let harness = Self.harness()
        var told: [MacDatePickerElement] = []
        harness.control.selectedElementDidChange = { told.append($0) }

        harness.control.selectedElement = .second
        #expect(harness.field.selectedPart == .second && told.isEmpty)
        harness.control.selectedElement = .day
        harness.control.selectedElement = .dayPeriod
        #expect(harness.control.selectedElement == .second)
        harness.press(.left)
        #expect(told == [.minute])

        // The date comes back with a segment the date field has.
        harness.control.selectionKind = .native
        #expect(harness.control.selectedElement == .minute && harness.field.source.parts.contains(.day))
    }

    @Test func anObserverIsToldOnceForEachChangeByCodeOrByThePerson() {
        let harness = Self.harness()
        let record = Record()
        let observation = harness.control.observe(\.duration) { _, _ in record.count += 1 }
        defer { observation.invalidate() }

        harness.control.duration = 10
        harness.control.duration = 10
        #expect(record.count == 1)
        harness.field.select(.second)
        harness.press(.up)
        #expect(record.count == 2 && harness.control.value(forKey: "duration") as? TimeInterval == 11)
        harness.control.maxDuration = 5
        #expect(record.count == 3 && harness.control.duration == 5)
        harness.press(.up)
        #expect(record.count == 3)
    }

    @Test func theValueBindingReadsAndWritesTheSeconds() {
        let harness = Self.harness()
        let model = Model()
        harness.control.bind(.value, to: model, withKeyPath: #keyPath(Model.seconds), options: nil)
        #expect(harness.control.duration == 60)

        model.seconds = 120
        #expect(harness.control.duration == 120 && harness.receiver.actions == 0 && model.writes == 1)
        harness.field.select(.second)
        harness.press(.up)
        #expect(model.seconds == 121 && model.writes == 2 && harness.receiver.actions == 1)
        // A value set by code stays in the control, as with a date.
        harness.control.duration = 300
        #expect(model.seconds == 121)
    }

    @Test func copyWritesTheTextAndPasteReadsADuration() {
        let harness = Self.harness()
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        var refusals = 0
        harness.field.pasteboard = pasteboard
        harness.field.refuse = { refusals += 1 }

        harness.field.copy(nil)
        #expect(pasteboard.string(forType: .string) == "1:02:03")
        pasteboard.clearContents()
        pasteboard.setString("4:05:06", forType: .string)
        harness.field.paste(nil)
        #expect(harness.control.duration == 4 * 3_600 + 5 * 60 + 6 && harness.receiver.actions == 1)
        pasteboard.clearContents()
        pasteboard.setString("December", forType: .string)
        harness.field.paste(nil)
        #expect(refusals == 1 && harness.receiver.actions == 1)
        // Nothing clears a duration, so Cut is not offered.
        harness.field.cut(nil)
        #expect(harness.control.duration == 4 * 3_600 + 5 * 60 + 6)
    }

    @Test func theWalkFromTheWindowReachesEachPartWithItsNameAndValue() throws {
        let harness = Self.harness()
        let content = try #require(Offscreen.window(holding: harness.control).contentView)
        let area = try #require(content.accessibilityChildren()?.first as? NSAccessibilityProtocol)
        let parts = (area.accessibilityChildren() ?? []).compactMap { $0 as? NSAccessibilityProtocol }
        let field = try #require(parts.first)
        let segments = (field.accessibilityChildren() ?? []).compactMap { $0 as? NSAccessibilityElement }

        #expect(area.accessibilityRole()?.rawValue == "AXDateTimeArea")
        #expect(area.accessibilityValue() as? TimeInterval == 3_723)
        #expect(parts.map { $0.accessibilityRole() } == [.group, .incrementor])
        #expect(field.accessibilityValue() as? TimeInterval == 3_723)
        #expect((field as? NSView)?.accessibilityValueDescription() == "1:02:03")
        #expect(segments.map { $0.accessibilityRole() } == [.incrementor, .incrementor, .incrementor])
        #expect(segments.map { $0.accessibilityLabel() } == ["hour", "minute", "second"])
        #expect(segments.map { $0.accessibilityValue() as? String } == ["1", "02", "03"])
        #expect(segments.allSatisfy { !$0.accessibilityFrameInParentSpace().isEmpty })
        #expect(segments.map { $0.isAccessibilitySelected() } == [true, false, false])

        // Assistive technology steps a part, and the action is sent as for a key.
        #expect(segments[2].accessibilityPerformIncrement())
        #expect(harness.control.duration == 3_724 && harness.receiver.actions == 1)
        #expect(harness.control.selectedElement == .second)
        #expect(!field.isAccessibilitySelectorAllowed(#selector(NSAccessibilityProtocol.accessibilityPerformDelete)))
    }

    @Test func aRightToLeftLocaleKeepsTheNumbersInOrderAndPutsTheStepperOnItsTrailingSide() {
        let harness = Self.harness(locale: "he_IL")

        #expect(harness.field.source.isRightToLeft)
        #expect(harness.control.stepper.frame.maxX <= harness.field.frame.minX)
        // The hours stay on the left: a time is written left to right in a right-to-left line.
        #expect(harness.field.drawnParts == [.hour, .minute, .second])
        harness.press(.right)
        #expect(harness.control.selectedElement == .minute)

        let arabic = Self.harness(locale: "ar_SA")
        #expect(Self.text(of: arabic).unicodeScalars.contains { $0.value == 0x661 })
        arabic.type("\u{664}\u{665}", into: .second)
        #expect(arabic.control.duration == 3_600 + 2 * 60 + 45)
    }

    // MARK: Pictures

    @Test func theDurationFieldIsDrawn() throws {
        let english = Self.harness()
        try Snapshot.write(english.control, named: "duration-en")
        try Snapshot.write(english.control, named: "duration-en-dark", dark: true)

        let selected = Self.harness()
        let window = Offscreen.window(holding: selected.control)
        selected.field.marksSelectionWithoutKeyWindow = true
        window.makeFirstResponder(selected.control)
        selected.control.selectedElement = .minute
        try Snapshot.write(selected.control, named: "duration-selected-minute")
        try Snapshot.write(selected.control, named: "duration-selected-minute-dark", dark: true)
        window.makeFirstResponder(nil)

        for (locale, name) in [("he_IL", "he"), ("ar_SA", "ar")] {
            let rightToLeft = Self.harness(locale: locale)
            try Snapshot.write(rightToLeft.control, named: "duration-right-to-left-\(name)")
            try Snapshot.write(rightToLeft.control, named: "duration-right-to-left-\(name)-dark", dark: true)
        }

        let long = Self.harness()
        long.control.maxDuration = 9_999 * 3_600
        long.control.duration = 1_234 * 3_600 + 56 * 60 + 7
        long.control.datePickerStyle = .textField
        long.control.sizeToFit()
        try Snapshot.write(long.control, named: "duration-long-plain-field")
    }

    // MARK: SwiftUI

    private final class Box {
        var seconds: TimeInterval = 3_723
        var duration = Duration.seconds(3_723)
    }

    @Test func theSwiftUIPickerBindsTheSecondsInEveryStyle() throws {
        let box = Box()
        let binding = Binding(get: { box.seconds }, set: { box.seconds = $0 })
        let control = try Offscreen.control(
            hosting: MacDatePicker("Length", duration: binding, maxDuration: 10 * 3_600)
                .environment(\.locale, Locale(identifier: "en_US")))

        #expect(control.selectionKind == .duration && control.duration == 3_723)
        #expect(control.maxDuration == 10 * 3_600 && !control.field.isHidden)
        #expect(control.field.source.text == "1:02:03")
        control.field.select(.second)
        control.field.step(.up)
        #expect(box.seconds == 3_724)

        let graphical = try Offscreen.control(
            hosting: MacDatePicker("Length", duration: binding).macDatePickerStyle(.graphical))
        #expect(!graphical.field.isHidden && graphical.graphical.isHidden && graphical.maxDuration == 86_399)
        let plain = try Offscreen.control(
            hosting: MacDatePicker("Length", duration: binding).macDatePickerStyle(.field))
        #expect(plain.stepper.isHidden && plain.selectionKind == .duration)
    }

    @Test func theSwiftUIPickerBindsADurationInWholeSeconds() throws {
        let box = Box()
        let binding = Binding(get: { box.duration }, set: { box.duration = $0 })
        let control = try Offscreen.control(
            hosting: MacDatePicker(duration: binding, maxDuration: .seconds(2 * 3_600)) { Text(verbatim: "") })

        #expect(control.duration == 3_723 && control.maxDuration == 2 * 3_600)
        control.field.select(.hour)
        control.field.step(.up)
        // The step stops at the longest duration.
        #expect(box.duration == .seconds(2 * 3_600))
    }
}
