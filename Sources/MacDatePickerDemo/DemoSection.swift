import AppKit
import SwiftUI

/// One capability: its name, and what builds its four controls.
struct DemoRow {
    let title: String
    var note: String?
    let appKit: @MainActor (AppKitCells) -> DemoPair<NSView>
    let swiftUI: @MainActor (SwiftUICells) -> DemoPair<AnyView>
}

/// The rows the window shows together, under one name of the sidebar.
struct DemoSection {
    let title: String
    let rows: [DemoRow]

    /// The name of the section in a file name.
    var slug: String { title.lowercased().replacing(" ", with: "-") }

    static let all = [
        DemoSection(title: DemoText.Section.styles, rows: styleRows),
        DemoSection(title: DemoText.Section.selection, rows: selectionRows),
        DemoSection(title: DemoText.Section.calendar, rows: calendarRows),
        DemoSection(title: DemoText.Section.field, rows: fieldRows),
        DemoSection(title: DemoText.Section.look, rows: lookRows),
        DemoSection(title: DemoText.Section.containers, rows: containerRows),
    ]
}
