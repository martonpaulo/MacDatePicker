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
    /// Each control of the title row: the recommended target, taller than the header, so it
    /// reaches into the padding above and the gap below (#87).
    static let navigationButton = PickerStyle.Target.recommended
    static let cornerRadius = PickerStyle.Radius.surface
    /// The title starts where the first column's digits start.
    static let titleInset = PickerStyle.Spacing.textInset

    /// The diameter of a dot mark of each size, in the proportions of the iOS decorations. A
    /// switch, not an array read by the raw value, so a new size cannot read past its end.
    static func dotMark(_ size: MacDatePickerMark.Size) -> CGFloat {
        switch size {
        case .small: PickerPrimitive.Points.pt3
        case .medium: PickerPrimitive.Points.pt4
        case .large: PickerPrimitive.Points.pt5
        }
    }

    /// The longer side of an image mark of each size.
    static func imageMark(_ size: MacDatePickerMark.Size) -> CGFloat {
        switch size {
        case .small: PickerPrimitive.Points.pt6
        case .medium: PickerPrimitive.Points.pt8
        case .large: PickerPrimitive.Points.pt10
        }
    }
    /// From the bottom of a day's square up to the centre of its mark.
    static let markInset = PickerPrimitive.Points.pt6
    /// How far the day numbers move up to make room, only while the app gives marks.
    static let markedNumberLift = PickerPrimitive.Points.pt3

    /// Between the title and the symbol that says it opens the month and year menu.
    static let jumpSymbolGap = PickerStyle.Spacing.rowGap
    static let jumpSymbolWidth = PickerPrimitive.Points.pt10
    static let jumpSymbol = "chevron.up.chevron.down"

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
