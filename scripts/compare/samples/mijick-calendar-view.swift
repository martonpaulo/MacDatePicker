import MijickCalendarView
import SwiftUI

private struct SampleView: View {
    @State private var date: Date?

    var body: some View {
        MCalendarView(selectedDate: $date, selectedRange: nil)
    }
}

func makeSampleView() -> NSView {
    NSHostingView(rootView: SampleView())
}
