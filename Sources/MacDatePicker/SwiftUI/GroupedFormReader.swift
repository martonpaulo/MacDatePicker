import SwiftUI

/// Tells whether a view stands in a grouped form.
///
/// SwiftUI has no value that says so. In a grouped form, and in no other container measured on
/// macOS 27 (a window, a form in columns, a list, a group box), it aligns the content of a
/// `LabeledContent` to the trailing edge through `multilineTextAlignment`, a public value. A
/// `LabeledContent` with a hidden label, or in a style of the app's own, gives nothing, so this
/// one, which takes no room, shows its label in the automatic style (#188).
///
/// shortcut: an app that sets `multilineTextAlignment(.trailing)` around a picker outside a form
/// gets the stepper inside the box too, as a row inside a row of a form reads the same value; read
/// the form itself when SwiftUI has a public value for it.
struct GroupedFormReader: ViewModifier {
    @Binding var isInGroupedForm: Bool

    func body(content: Content) -> some View {
        content.background {
            LabeledContent {
                Reading()
            } label: {
                EmptyView()
            }
            .labelsVisibility(.visible)
            .labeledContentStyle(.automatic)
            .frame(width: 0, height: 0)
            .hidden()
            .onPreferenceChange(Answer.self) { isInGroupedForm = $0 }
        }
    }

    private struct Answer: PreferenceKey {
        static let defaultValue = false
        static func reduce(value: inout Bool, nextValue: () -> Bool) { value = value || nextValue() }
    }

    private struct Reading: View {
        @Environment(\.multilineTextAlignment) private var alignment

        var body: some View {
            Text(verbatim: "").preference(key: Answer.self, value: alignment == .trailing)
        }
    }
}
