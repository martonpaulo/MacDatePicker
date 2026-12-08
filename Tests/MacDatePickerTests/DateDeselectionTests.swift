import AppKit
import SwiftUI
import Testing

@testable import MacDatePicker

/// A click on the selected day of an optional date clears it only with `allowsDeselectingDate`,
/// as `UICalendarView` clears its single date on a second tap only when its delegate lets `nil`
/// be selected (#93). A click goes through `mouseDown(with:)`.
@Suite struct DateDeselectionTests {
    private typealias Harness = FieldHarness

    /// December 2026 in the graphical style, in a window, with 17 December as the date.
    private static func harness(_ kind: MacDatePickerSelectionKind, deselects: Bool) -> (Harness, NSWindow) {
        let harness = Harness(.yearMonthDay)
        harness.control.datePickerStyle = .clockAndCalendar
        harness.control.selectionKind = kind
        harness.control.allowsDeselectingDate = deselects
        harness.control.sizeToFit()
        let window = Offscreen.window(holding: harness.control)
        harness.control.layoutSubtreeIfNeeded()
        harness.reset()
        return (harness, window)
    }

    private static func click(_ day: Int, in harness: Harness) throws {
        let month = harness.control.graphical.monthView
        let index = try #require(month.grid.days.firstIndex { $0.isInDisplayedMonth && $0.label == String(day) })
        let rect = month.dayRect(at: index)
        let point = CGPoint(x: rect.midX, y: rect.midY)
        month.mouseDown(with: try Keys.mouse(.leftMouseDown, at: point, in: month))
        month.mouseUp(with: try Keys.mouse(.leftMouseUp, at: point, in: month))
    }

    @Test func withTheSwitchOffAClickOnTheSelectedDayChangesNothing() throws {
        let (harness, _) = Self.harness(.optionalDate, deselects: false)
        #expect(!MacDatePickerControl(frame: .zero).allowsDeselectingDate)

        try Self.click(17, in: harness)

        #expect(harness.control.selectedDate == Harness.date(2026, 12, 17) && harness.receiver.actions == 0)
    }

    @Test func withTheSwitchOnAClickOnTheSelectedDayClearsTheDateWithOneAction() throws {
        let (harness, _) = Self.harness(.optionalDate, deselects: true)

        try Self.click(17, in: harness)
        #expect(harness.control.selectedDate == nil && harness.receiver.actions == 1)
        #expect(harness.control.graphical.monthView.grid.days.allSatisfy { $0.rangePosition == nil })

        // Another click picks the day again, and a click on another day moves the date.
        try Self.click(17, in: harness)
        #expect(harness.control.selectedDate == Harness.date(2026, 12, 17) && harness.receiver.actions == 2)
        try Self.click(10, in: harness)
        #expect(harness.control.selectedDate == Harness.date(2026, 12, 10) && harness.receiver.actions == 3)
    }

    /// Delete clears the date whatever the switch says.
    @Test func deleteClearsTheDateEitherWay() {
        for deselects in [false, true] {
            let (harness, _) = Self.harness(.optionalDate, deselects: deselects)
            harness.control.graphical.monthView.deleteBackward(nil)
            #expect(harness.control.selectedDate == nil && harness.receiver.actions == 1)
        }
    }

    /// A required date ignores the switch.
    @Test func aRequiredDateIgnoresTheSwitch() throws {
        let (harness, _) = Self.harness(.native, deselects: true)

        try Self.click(17, in: harness)

        #expect(harness.control.selectedDate == Harness.date(2026, 12, 17) && harness.receiver.actions == 0)
    }

    @Test func theSwiftUIModifierTurnsTheSwitchOn() throws {
        let date = Binding<Date?>.constant(Harness.date(2026, 12, 17))
        let plain = try Offscreen.control(hosting: MacDatePicker("Date", selection: date))
        let on = try Offscreen.control(hosting: MacDatePicker("Date", selection: date).macDatePickerDateDeselection())

        #expect(!plain.allowsDeselectingDate && on.allowsDeselectingDate)
    }
}
