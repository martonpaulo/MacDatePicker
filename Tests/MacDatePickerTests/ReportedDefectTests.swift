import AppKit
import Testing

@testable import MacDatePicker

/// The cases developers report most about the native control, each held by a test: the action
/// sent twice or not on Return, and the picker inside a table or a menu
/// (`docs/research/2026-12-missing-capabilities.md`). Escape is in `OverlayEscapeTests`.
@Suite struct ReportedDefectTests {
    private typealias Harness = FieldHarness

    // MARK: The action

    @Test func aStepByKeyByStepperOrByTypingSendsOneAction() {
        let harness = Harness()
        harness.field.select(.day)

        harness.press(.up)
        #expect(harness.receiver.actions == 1)

        // A press steps once; holding it would repeat, and the release sends nothing.
        harness.control.stepper.press(.up)
        harness.control.stepper.release()
        #expect(harness.receiver.actions == 2 && harness.control.dateValue == Harness.date(2026, 12, 19))

        // One digit waits and sends nothing; the action is sent once, when the value is final.
        harness.type("1")
        #expect(harness.receiver.actions == 2)
        harness.time.fire()
        #expect(harness.receiver.actions == 3 && harness.control.dateValue == Harness.date(2026, 12, 1))
        harness.time.fire()
        #expect(harness.receiver.actions == 3)

        // Two digits are final at once, and the end of the delay sends nothing more.
        harness.type("21", into: .day)
        #expect(harness.receiver.actions == 4)
        harness.time.fire()
        #expect(harness.receiver.actions == 4)

        // A value that is already the value is no change.
        harness.type("21", into: .day)
        harness.time.fire()
        #expect(harness.receiver.actions == 4)
    }

    /// The native graphical style sends its action on the press and again on the release.
    @Test func aClickOnADaySendsOneActionForThePressAndTheRelease() throws {
        let harness = Harness()
        harness.control.datePickerStyle = .clockAndCalendar
        harness.control.sizeToFit()
        let window = Offscreen.window(holding: harness.control)
        harness.control.layoutSubtreeIfNeeded()
        harness.reset()
        let month = harness.control.graphical.monthView
        let index = try #require(month.grid.days.firstIndex { $0.label == "10" && $0.isInDisplayedMonth })
        let rect = month.dayRect(at: index)
        let point = CGPoint(x: rect.midX, y: rect.midY)

        month.mouseDown(with: try Keys.mouse(.leftMouseDown, at: point, in: month))
        month.mouseUp(with: try Keys.mouse(.leftMouseUp, at: point, in: month))
        #expect(harness.control.dateValue == Harness.date(2026, 12, 10))
        #expect(harness.receiver.actions == 1)

        // The same day again changes nothing and sends nothing.
        month.mouseDown(with: try Keys.mouse(.leftMouseDown, at: point, in: month))
        month.mouseUp(with: try Keys.mouse(.leftMouseUp, at: point, in: month))
        #expect(harness.receiver.actions == 1)
        #expect(window.firstResponder === month)
    }

    @Test func returnMakesTheTypedDigitFinalAndSendsTheActionOnce() throws {
        let harness = Harness()
        let (_, spy) = Keys.inWindow(harness)
        harness.type("1", into: .day)
        #expect(harness.receiver.actions == 0)

        harness.field.keyDown(with: try Keys.down(Keys.returnKey))

        #expect(harness.control.dateValue == Harness.date(2026, 12, 1))
        #expect(harness.receiver.actions == 1 && spy.keys == 0)
        harness.time.fire()
        #expect(harness.receiver.actions == 1)
    }

    /// With nothing typed, Return is not the field's: it goes on, so a default button still works.
    @Test func returnWithNothingTypedGoesToTheNextResponderAndSendsNothing() throws {
        let harness = Harness()
        let (_, spy) = Keys.inWindow(harness)

        harness.field.keyDown(with: try Keys.down(Keys.returnKey))

        #expect(spy.keys == 1 && harness.receiver.actions == 0)
        #expect(harness.control.dateValue == Harness.date(2026, 12, 17))
    }

    @Test func aValueSetByCodeSendsNoAction() {
        let harness = Harness()
        let control = harness.control

        control.dateValue = Harness.date(2026, 12, 1)
        control.objectValue = Harness.date(2026, 12, 2)
        control.minDate = Harness.date(2026, 12, 10)
        control.maxDate = Harness.date(2026, 12, 20)
        control.datePickerMode = .range
        control.timeInterval = 86400
        control.datePickerElements = .yearMonthDay
        control.selectedElement = .year
        control.selectionKind = .optionalDate
        control.selectedDate = nil
        control.selectedDate = Harness.date(2026, 12, 15)

        #expect(harness.receiver.actions == 0)
        #expect(control.dateValue == Harness.date(2026, 12, 15))
    }

    // MARK: Inside a table

    /// A view-based table with one picker in each row.
    private final class Rows: NSObject, NSTableViewDataSource, NSTableViewDelegate {
        let harnesses = [Harness(.yearMonthDay), Harness(.yearMonthDay), Harness(.yearMonthDay)]

        func numberOfRows(in tableView: NSTableView) -> Int { harnesses.count }

        func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
            harnesses[row].control
        }
    }

    private static func table(of rows: Rows) -> (NSTableView, NSWindow) {
        let table = NSTableView(frame: CGRect(x: 0, y: 0, width: 400, height: 200))
        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("date"))
        column.width = 300
        table.addTableColumn(column)
        table.rowHeight = rows.harnesses[0].control.intrinsicContentSize.height
        table.dataSource = rows
        table.delegate = rows
        let window = Offscreen.window(holding: table)
        table.reloadData()
        table.layoutSubtreeIfNeeded()
        return (table, window)
    }

    @Test func aPickerInATableCellTakesTheFocusTheKeysAndTheStepper() throws {
        let rows = Rows()
        let (table, window) = Self.table(of: rows)
        let harness = rows.harnesses[1]
        let cell = try #require(table.view(atColumn: 0, row: 1, makeIfNecessary: true))
        #expect(cell === harness.control && harness.control.window === window)
        #expect(harness.control.frame.height >= harness.control.intrinsicContentSize.height)
        harness.control.layoutSubtreeIfNeeded()

        // The table lets the field and the stepper take a click, and the click reaches them.
        let day = try #require(harness.field.rect(of: .day))
        let point = CGPoint(x: day.midX, y: day.midY)
        let press = try Keys.mouse(.leftMouseDown, at: point, in: harness.field)
        #expect(table.validateProposedFirstResponder(harness.field, for: press))
        #expect(table.validateProposedFirstResponder(harness.control.stepper, for: press))
        let content = try #require(window.contentView)
        #expect(content.hitTest(content.convert(harness.field.convert(point, to: nil), from: nil)) === harness.field)

        harness.field.mouseDown(with: press)
        #expect(window.firstResponder === harness.field && harness.control.selectedElement == .day)

        harness.field.keyDown(with: try Keys.down((characters: "9", code: 25)))
        harness.time.fire()
        harness.control.stepper.press(.up)
        harness.control.stepper.release()
        #expect(harness.control.dateValue == Harness.date(2026, 12, 10))
        #expect(harness.receiver.actions == 2)
        // The other rows did not move.
        #expect(rows.harnesses[0].control.dateValue == Harness.date(2026, 12, 17))
    }

    @Test func theSelectedSegmentIsMarkedInASelectedRowOfATable() throws {
        let rows = Rows()
        let (table, window) = Self.table(of: rows)
        let harness = rows.harnesses[1]
        _ = table.view(atColumn: 0, row: 1, makeIfNecessary: true)
        harness.field.marksSelectionWithoutKeyWindow = true

        table.selectRowIndexes([1], byExtendingSelection: false)
        #expect(window.makeFirstResponder(harness.control))
        harness.control.selectedElement = .year

        #expect(window.firstResponder === harness.field && harness.field.marksSelection)
        #expect(table.selectedRow == 1)
        // The field keeps its own surface and text colour on the row's highlight.
        #expect(harness.field.look.isBezeled && harness.field.look.textColor == NSDatePicker().textColor)
        try Snapshot.write(table, named: "table-selected-row")
        try Snapshot.write(table, named: "table-selected-row-dark", dark: true)
    }

    // MARK: Inside a menu item

    @Test func aPickerAsTheViewOfAMenuItemHasItsSizeAndTakesKeysAndSteps() {
        let harness = Harness(.yearMonthDay)
        let menu = NSMenu()
        let item = NSMenuItem()
        harness.control.sizeToFit()
        item.view = harness.control
        menu.addItem(item)
        menu.update()

        #expect(item.view === harness.control && harness.control.isEnabled)
        #expect(harness.control.frame.size == harness.control.intrinsicContentSize)
        #expect(harness.control.frame.width > 0)
        // A menu gives the keys only to a view that asks for a key window, as a text field does.
        #expect(harness.field.acceptsFirstResponder && harness.field.needsPanelToBecomeKey)

        // The menu is closed, so the control has no window: the keys and the stepper still work.
        #expect(harness.control.window == nil)
        harness.field.select(.day)
        harness.press(.up)
        harness.control.stepper.press(.down)
        harness.control.stepper.release()
        harness.type("03", into: .month)

        #expect(harness.control.dateValue == Harness.date(2026, 3, 17))
        #expect(harness.receiver.actions == 3)
    }
}
