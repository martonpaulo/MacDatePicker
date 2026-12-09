import JTAppleCalendar
import UIKit

// The month view shows nothing without a data source, a delegate and a cell class, so the sample
// gives it the smallest of each.
private final class SampleViewController: UIViewController, JTACMonthViewDataSource, JTACMonthViewDelegate {
    private let cellIdentifier = "day"

    override func loadView() {
        let monthView = JTACMonthView()
        monthView.register(JTACDayCell.self, forCellWithReuseIdentifier: cellIdentifier)
        monthView.calendarDataSource = self
        monthView.calendarDelegate = self
        view = monthView
    }

    func configureCalendar(_ calendar: JTACMonthView) -> ConfigurationParameters {
        let start = Date()
        let end = Calendar.current.date(byAdding: .year, value: 1, to: start) ?? start
        return ConfigurationParameters(startDate: start, endDate: end)
    }

    func calendar(
        _ calendar: JTACMonthView, cellForItemAt date: Date, cellState: CellState, indexPath: IndexPath
    ) -> JTACDayCell {
        calendar.dequeueReusableJTAppleCell(withReuseIdentifier: cellIdentifier, for: indexPath)
    }

    func calendar(
        _ calendar: JTACMonthView, willDisplay cell: JTACDayCell, forItemAt date: Date, cellState: CellState,
        indexPath: IndexPath
    ) {}
}

func makeSampleViewController() -> UIViewController {
    SampleViewController()
}
