import ExtendedDatePicker
import SwiftUI

private struct SampleView: View {
    @State private var date = Date()

    var body: some View {
        ExtendedDatePicker(selectedDate: $date, dateRange: Date.distantPast...Date.distantFuture)
    }
}

func makeSampleView() -> NSView {
    NSHostingView(rootView: SampleView())
}
