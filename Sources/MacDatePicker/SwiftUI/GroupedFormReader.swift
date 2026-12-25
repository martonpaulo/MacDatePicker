import SwiftUI

/// Tells whether a view stands in a grouped form.
///
/// SwiftUI has no value that says so, but its own number field with arrows shows it: in a grouped
/// form the arrows stand inside the box, and everywhere else beside it, which makes the control
/// wider. So this reader measures a hidden one, which takes no room. Its value, size, font and
/// locale are fixed, so only the container changes its width: on macOS 27, 80 points in every place
/// of a grouped form and 103 in a window, a form in columns, a list and a group box, whatever text
/// alignment, field style, font or control size the app sets (#193).
struct GroupedFormReader: ViewModifier {
    @Binding var isInGroupedForm: Bool

    func body(content: Content) -> some View {
        content.background {
            Stepper(value: .constant(1), format: .number) { EmptyView() }
                .labelsHidden()
                .controlSize(.regular)
                .environment(\.font, nil)
                .environment(\.locale, Locale(identifier: "en_US"))
                .fixedSize()
                .onGeometryChange(for: Bool.self) { proxy in
                    proxy.size.width > 0 && proxy.size.width < PickerPrimitive.NativeField.widestWithArrowsInside
                } action: {
                    isInGroupedForm = $0
                }
                .frame(width: 0, height: 0)
                .hidden()
                .disabled(true)
                .accessibilityHidden(true)
        }
    }
}
