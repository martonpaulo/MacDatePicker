import SwiftUI

// Baseline: SwiftUI's own graphical date picker, in an AppKit window.
private struct SampleView: View {
    @State private var date = Date()

    var body: some View {
        DatePicker("", selection: $date).datePickerStyle(.graphical)
    }
}

func makeSampleView() -> NSView {
    NSHostingView(rootView: SampleView())
}
