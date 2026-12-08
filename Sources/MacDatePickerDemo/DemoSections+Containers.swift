import AppKit
import MacDatePicker
import SwiftUI

/// The model a Cocoa binding reads and writes.
final class DemoModel: NSObject {
    @objc dynamic var date = DemoData.date

    func addDay(in calendar: Calendar) {
        date = Self.dayAfter(date, in: calendar)
    }

    static func dayAfter(_ date: Date, in calendar: Calendar) -> Date {
        calendar.date(byAdding: .day, value: 1, to: date) ?? date
    }
}

enum ContainerCells {
    /// A control bound to a model, the model as a label beside it, and a button that changes
    /// the model.
    static func bound(_ control: NSControl, settings: DemoSettings) -> NSView {
        let model = DemoModel()
        let key = #keyPath(DemoModel.date)
        control.bind(.value, to: model, withKeyPath: key)
        let formatter = DateFormatter()
        formatter.locale = settings.locale
        formatter.calendar = settings.calendar
        formatter.dateStyle = .medium
        formatter.timeStyle = .medium
        let label = AppKitCells.label("", style: .subheadline, color: .secondaryLabelColor)
        label.formatter = formatter
        label.bind(.value, to: model, withKeyPath: key)
        let button = DemoButton(DemoText.Control.addDay) { model.addDay(in: settings.calendar) }
        return AppKitCells.column([control, label, button])
    }

    /// A button that opens a menu whose first item is the control.
    static func menuButton(showing control: NSControl) -> NSView {
        control.sizeToFit()
        let menu = NSMenu()
        let item = NSMenuItem()
        item.view = control
        menu.addItem(item)
        menu.addItem(.separator())
        let close = menu.addItem(
            withTitle: DemoText.Control.closeMenu, action: #selector(NSMenu.cancelTracking), keyEquivalent: "")
        close.target = menu
        let button = DemoButton(DemoText.Control.openMenu) {}
        button.handler = { [weak button] in
            guard let button else { return }
            menu.popUp(positioning: nil, at: CGPoint(x: button.bounds.minX, y: button.bounds.maxY), in: button)
        }
        return button
    }
}

/// A view-based table with a picker in each row, as high and as wide as its rows.
final class DemoTable: NSTableView, NSTableViewDataSource, NSTableViewDelegate {
    private var makeControl: () -> NSControl = { NSControl() }

    convenience init(makeControl: @escaping () -> NSControl) {
        self.init(frame: .zero)
        self.makeControl = makeControl
        columnAutoresizingStyle = .noColumnAutoresizing
        let control = makeControl()
        let picker = control.fittingSize
        let titles = DemoText.Control.tableRows.map { AppKitCells.label($0).fittingSize.width }
        for width in [titles.max() ?? 0, picker.width] {
            let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier(String(numberOfColumns)))
            column.width = width
            column.minWidth = width
            column.maxWidth = width
            addTableColumn(column)
        }
        headerView = nil
        style = .plain
        // A native stepper is higher than the size its control reports.
        rowHeight = max(picker.height, control.intrinsicContentSize.height) + intercellSpacing.height * 2
        dataSource = self
        delegate = self
        reloadData()
        selectRowIndexes([1], byExtendingSelection: false)
    }

    /// As wide as the columns and as high as the rows, with the space between the cells.
    override var intrinsicContentSize: NSSize {
        let columns = tableColumns.map { $0.width + intercellSpacing.width }.reduce(0, +)
        return NSSize(width: columns, height: (rowHeight + intercellSpacing.height) * CGFloat(numberOfRows))
    }

    func numberOfRows(in tableView: NSTableView) -> Int { DemoText.Control.tableRows.count }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        tableColumn == tableColumns.first ? AppKitCells.label(DemoText.Control.tableRows[row]) : makeControl()
    }
}

/// A SwiftUI list with a picker in each row.
struct ListDemo<Picker: View>: View {
    let size: CGSize
    @ViewBuilder let picker: (Binding<Date>) -> Picker
    @State private var selection: String? = DemoText.Control.tableRows[1]

    var body: some View {
        List(DemoText.Control.tableRows, id: \.self, selection: $selection) { row in
            HStack {
                Text(verbatim: row)
                Spacer()
                DemoState(value: DemoData.date, content: picker).labelsHidden()
            }
        }
        .frame(width: size.width, height: size.height)
    }
}

/// A SwiftUI picker on a state, the state as a text beside it, and a button that changes it.
struct BoundStateDemo<Picker: View>: View {
    @ViewBuilder let picker: (Binding<Date>) -> Picker
    @State private var date = DemoData.date
    @Environment(\.calendar) private var calendar

    var body: some View {
        VStack(alignment: .leading) {
            picker($date)
            Text(date, format: Date.FormatStyle(date: .abbreviated, time: .standard))
                .font(.subheadline).foregroundStyle(.secondary)
            Button(DemoText.Control.addDay) { date = DemoModel.dayAfter(date, in: calendar) }
        }
    }
}

/// The selected segment of a field, set by buttons and shown as text, on the AppKit control.
enum SelectedElementCell {
    static func title(of element: MacDatePickerElement?) -> String {
        DemoText.Control.elements.first { $0.element == element }?.title ?? DemoText.Control.noElement
    }

    static func view(_ cells: AppKitCells) -> NSView {
        let status = AppKitCells.label("", style: .subheadline, color: .secondaryLabelColor)
        let control = cells.mac(AppKitCells.field)
        let show = { status.stringValue = title(of: control.selectedElement) }
        control.selectedElementDidChange = { [weak status] in status?.stringValue = title(of: $0) }
        let buttons = DemoText.Control.elements.map { item in
            DemoButton(item.title) {
                control.selectedElement = item.element
                control.window?.makeFirstResponder(control)
                show()
            }
        }
        show()
        return AppKitCells.column([control, AppKitCells.line(buttons), status])
    }
}

/// The same on the SwiftUI view, with `focused(_:)`.
struct SelectedElementDemo: View {
    @State private var date = DemoData.date
    @State private var element: MacDatePickerElement?
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading) {
            MacDatePicker(selection: $date) { SwiftUICells.label }
                .macDatePickerStyle(.field)
                .macDatePickerSelectedElement($element)
                .focused($isFocused)
            HStack {
                ForEach(DemoText.Control.elements, id: \.element) { item in
                    Button(item.title) {
                        element = item.element
                        isFocused = true
                    }
                }
            }
            Text(verbatim: SelectedElementCell.title(of: element)).font(.subheadline).foregroundStyle(.secondary)
        }
    }
}

extension DemoSection {
    static let containerRows: [DemoRow] = [
        DemoRow(
            title: DemoText.Row.bindings, note: DemoText.Note.bindings,
            appKit: {
                DemoPair(
                    native: ContainerCells.bound($0.native(), settings: $0.settings),
                    mac: ContainerCells.bound($0.mac(), settings: $0.settings))
            },
            swiftUI: {
                DemoPair(
                    native: $0.cell(BoundStateDemo { DatePicker(selection: $0) { SwiftUICells.label } }),
                    mac: $0.cell(BoundStateDemo { MacDatePicker(selection: $0) { SwiftUICells.label } }))
            }),
        DemoRow(
            title: DemoText.Row.table, note: DemoText.Note.table,
            appKit: { cells in
                DemoPair(
                    native: DemoTable { cells.native() }, mac: DemoTable { cells.mac() })
            },
            swiftUI: { cells in
                let table = DemoTable { AppKitCells(settings: cells.settings).mac() }.intrinsicContentSize
                let size = CGSize(width: table.width, height: table.height * 2)
                return DemoPair(
                    native: cells.cell(ListDemo(size: size) { DatePicker(selection: $0) { SwiftUICells.label } }),
                    mac: cells.cell(ListDemo(size: size) { MacDatePicker(selection: $0) { SwiftUICells.label } }))
            }),
        DemoRow(
            title: DemoText.Row.menuItem, note: DemoText.Note.menuItem,
            appKit: {
                DemoPair(
                    native: ContainerCells.menuButton(showing: $0.native()),
                    mac: ContainerCells.menuButton(showing: $0.mac()))
            },
            swiftUI: { _ in DemoPair() }),
    ]
}
