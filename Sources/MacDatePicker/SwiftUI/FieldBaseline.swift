import SwiftUI

/// Gives SwiftUI the baseline of the text styles' text. SwiftUI does not read the baseline offsets
/// of an AppKit view it hosts, so a form put the field under its label
/// ([#186](https://github.com/martonpaulo/MacDatePicker/issues/186)).
struct FieldBaseline: ViewModifier {
    /// Whether the picker is a text style: the graphical style has no one line of text.
    let isField: Bool
    @Environment(\.controlSize) private var controlSize

    func body(content: Content) -> some View {
        // The line of text is centred in the control.
        let font = PickerStyle.Font.field(for: MacDatePickerHost.controlSize(controlSize))
        let belowCentre = isField ? FieldMetrics.baselineBelowCentre(of: font) : nil
        content
            .alignmentGuide(.firstTextBaseline) { size in
                belowCentre.map { size[VerticalAlignment.center] + $0 } ?? size[.firstTextBaseline]
            }
            .alignmentGuide(.lastTextBaseline) { size in
                belowCentre.map { size[VerticalAlignment.center] + $0 } ?? size[.lastTextBaseline]
            }
    }
}
