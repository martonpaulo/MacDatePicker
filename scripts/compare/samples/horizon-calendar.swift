import HorizonCalendar
import UIKit

func makeSampleViewController() -> UIViewController {
    let controller = UIViewController()
    let calendar = Calendar.current
    let start = Date()
    let end = calendar.date(byAdding: .year, value: 1, to: start) ?? start
    let content = CalendarViewContent(
        calendar: calendar,
        visibleDateRange: start...end,
        monthsLayout: .vertical(options: VerticalMonthsLayoutOptions())
    )
    controller.view = CalendarView(initialContent: content)
    return controller
}
