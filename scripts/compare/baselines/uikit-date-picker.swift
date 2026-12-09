import UIKit

// Baseline: the native inline date picker of iOS.
func makeSampleViewController() -> UIViewController {
    let controller = UIViewController()
    let picker = UIDatePicker()
    picker.preferredDatePickerStyle = .inline
    controller.view = picker
    return controller
}
