import AppKit
import MacDatePicker
import SwiftUI

/// The rows of one section as a grid: the AppKit form above the SwiftUI form, and the native
/// control beside MacDatePicker's. Every space is the system's own.
enum DemoSectionGrid {
    static func view(for section: DemoSection, settings: DemoSettings) -> NSGridView {
        let appKit = AppKitCells(settings: settings)
        let swiftUI = SwiftUICells(settings: settings)
        let grid = NSGridView()
        grid.translatesAutoresizingMaskIntoConstraints = false
        grid.xPlacement = .leading
        grid.yPlacement = .top
        // A native stepper draws past its frame, so the columns stand twice as far apart.
        grid.columnSpacing *= 2
        grid.addRow(with: [NSGridCell.emptyContentView, heading(DemoText.Column.native), heading(DemoText.Column.mac)])
        for row in section.rows {
            addWide(AppKitCells.label(row.title, style: .headline), to: grid)
            if let note = row.note { addWide(quiet(note), to: grid) }
            let controls = row.appKit(appKit)
            grid.addRow(with: [
                quiet(DemoText.Column.appKit), controls.native ?? missing(), controls.mac ?? missing(),
            ])
            let views = row.swiftUI(swiftUI)
            grid.addRow(with: [quiet(DemoText.Column.swiftUI), host(views.native), host(views.mac)])
            let rule = NSBox()
            rule.boxType = .separator
            addWide(rule, to: grid).cell(at: 0).xPlacement = .fill
        }
        direct(grid, settings.appKitDirection)
        return grid
    }

    private static func heading(_ text: String) -> NSView {
        AppKitCells.label(text, style: .subheadline, color: .secondaryLabelColor)
    }

    private static func quiet(_ text: String) -> NSView {
        AppKitCells.label(text, style: .subheadline, color: .secondaryLabelColor)
    }

    private static func missing() -> NSView {
        AppKitCells.label(DemoText.Column.noSuchSetting, style: .subheadline, color: .tertiaryLabelColor)
    }

    private static func host(_ view: AnyView?) -> NSView {
        view.map { NSHostingView(rootView: $0) } ?? missing()
    }

    /// Adds a view that spans every column.
    @discardableResult
    private static func addWide(_ view: NSView, to grid: NSGridView) -> NSGridRow {
        let row = grid.addRow(with: [view])
        row.mergeCells(in: NSRange(location: 0, length: grid.numberOfColumns))
        return row
    }

    /// Gives the layout direction to the demo's own views and to each control. A SwiftUI view
    /// takes it from its environment, and a control decides for its own parts.
    private static func direct(_ view: NSView, _ direction: NSUserInterfaceLayoutDirection) {
        view.userInterfaceLayoutDirection = direction
        if view is NSDatePicker || view is MacDatePickerControl || view is NSHostingView<AnyView> { return }
        for child in view.subviews { direct(child, direction) }
    }
}
