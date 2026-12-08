import AppKit
import MacDatePickerKit

/// The sizes of the month view, in points. The owner set them on the comparison sheet.
enum MonthMetrics {
    static let padding: CGFloat = 12
    static let headerHeight: CGFloat = 24
    static let weekdayHeight: CGFloat = 20
    static let rowGap: CGFloat = 4
    /// One day's square.
    static let cell: CGFloat = 30
    /// The circle of a selected day and the height of a range band.
    static let mark: CGFloat = 26
    static let navigationButton: CGFloat = 20
    static let cornerRadius: CGFloat = 14
    /// The title starts where the first column's digits start.
    static let titleInset: CGFloat = 8
    static let textSize: CGFloat = 13
    static let weekdayTextSize: CGFloat = 11
    static let disabledAlpha: CGFloat = 0.45
    static let rangeBandAlpha: CGFloat = 0.27
    static let outOfRangeAlpha: CGFloat = 0.55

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
}
