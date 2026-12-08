import AppKit
import MacDatePickerKit

/// The sizes of the month view. Each one composes a token; the owner set the values on the
/// comparison sheet.
enum MonthMetrics {
    static let padding = PickerStyle.Spacing.surfacePadding
    static let headerHeight = PickerPrimitive.Points.pt24
    static let weekdayHeight = PickerPrimitive.Points.pt20
    static let rowGap = PickerStyle.Spacing.rowGap
    /// One day's square.
    static let cell = PickerPrimitive.Points.pt30
    /// The circle of a selected day and the height of a range band.
    static let mark = PickerPrimitive.Points.pt26
    static let navigationButton = PickerStyle.Target.minimum
    static let cornerRadius = PickerStyle.Radius.surface
    /// The title starts where the first column's digits start.
    static let titleInset = PickerStyle.Spacing.textInset

    static let weeks = MonthGrid.dayCount / MonthGrid.daysPerWeek

    static let size = CGSize(
        width: padding * 2 + cell * CGFloat(MonthGrid.daysPerWeek),
        height: padding * 2 + headerHeight + weekdayHeight + rowGap * 2 + cell * CGFloat(weeks)
    )

    static let weekdayTop = padding + headerHeight + rowGap
    static let daysTop = weekdayTop + weekdayHeight + rowGap
}

/// The three controls at the trailing end of the title row.
enum MonthNavigationControl: Int, CaseIterable {
    case previous
    case today
    case next

    /// The system symbol drawn for the control. The previous month lies toward the leading edge.
    func symbolName(rightToLeft: Bool) -> String {
        switch self {
        case .today: "circlebadge.fill"
        case .previous: rightToLeft ? "chevron.right" : "chevron.left"
        case .next: rightToLeft ? "chevron.left" : "chevron.right"
        }
    }
}
