import FSCalendar
import UIKit

func makeSampleViewController() -> UIViewController {
    let controller = UIViewController()
    controller.view = FSCalendar(frame: .zero)
    return controller
}
