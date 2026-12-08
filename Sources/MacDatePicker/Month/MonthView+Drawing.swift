import AppKit
import MacDatePickerKit

/// The fonts of the day numbers for one drawing pass.
private struct DayFonts {
    let day: NSFont
    let selected: NSFont
    let today: NSFont
}

extension MonthView {
    override func draw(_ dirtyRect: NSRect) {
        drawSurface()
        drawTitle()
        drawNavigation()
        drawWeekdays()
        drawRangeBands()
        // The fonts are read once for the 42 days.
        let fonts = DayFonts(
            day: PickerStyle.Font.day, selected: PickerStyle.Font.selectedDay, today: PickerStyle.Font.today)
        for index in grid.days.indices { drawDay(at: index, fonts: fonts) }
    }

    private func drawSurface() {
        guard isBezeled else { return }
        NSBezierPath(roundedRect: outlineRect, xRadius: MonthMetrics.cornerRadius, yRadius: MonthMetrics.cornerRadius)
            .drawAsSurface()
    }

    private func drawTitle() {
        let font = PickerStyle.Font.title
        let leading = MonthMetrics.padding + MonthMetrics.titleInset
        let x = isRightToLeft ? bounds.maxX - leading - width(of: grid.title, font: font) : leading
        draw(
            grid.title, font: font, color: PickerStyle.Color.text, startingAt: x,
            centerY: MonthMetrics.padding + MonthMetrics.headerHeight / 2)
    }

    /// The arrows and the dot are system symbols, so their weight and size follow the system.
    private func drawNavigation() {
        for control in MonthNavigationControl.allCases {
            let rect = navigationRect(control)
            draw(
                symbol: control.symbolName(rightToLeft: isRightToLeft), color: PickerStyle.Color.secondaryText,
                centeredAt: CGPoint(x: rect.midX, y: rect.midY))
        }
    }

    private func drawWeekdays() {
        let font = PickerStyle.Font.weekday
        let centerY = MonthMetrics.weekdayTop + MonthMetrics.weekdayHeight / 2
        for (column, symbol) in grid.weekdaySymbols.enumerated() {
            draw(
                symbol, font: font, color: PickerStyle.Color.secondaryText,
                centeredAt: CGPoint(x: columnX(column) + MonthMetrics.cell / 2, y: centerY))
        }
    }

    /// One rounded band per week row, from the first to the last selected day of that row.
    private func drawRangeBands() {
        PickerStyle.Color.rangeBand.setFill()
        for row in 0..<MonthMetrics.weeks {
            let start = row * MonthGrid.daysPerWeek
            let selected = (start..<start + MonthGrid.daysPerWeek).filter {
                let position = grid.days[$0].rangePosition
                return position != nil && position != .single
            }
            guard let first = selected.first, let last = selected.last else { continue }
            let band = markRect(at: first).union(markRect(at: last))
            let radius = MonthMetrics.mark / 2
            NSBezierPath(roundedRect: band, xRadius: radius, yRadius: radius).fill()
        }
    }

    private func drawDay(at index: Int, fonts: DayFonts) {
        let day = grid.days[index]
        let isEnd = day.rangePosition != nil && day.rangePosition != .middle
        var color = day.isInDisplayedMonth ? PickerStyle.Color.text : PickerStyle.Color.quietText
        var font = fonts.day
        if !day.isSelectable { color = PickerStyle.Color.unavailableText }
        if isEnd {
            PickerStyle.Color.accent.setFill()
            NSBezierPath(ovalIn: markRect(at: index)).fill()
            color = PickerStyle.Color.onAccent
            font = fonts.selected
        } else if day.isToday {
            color = PickerStyle.Color.accent
            font = fonts.today
        }
        let rect = dayRect(at: index)
        draw(day.label, font: font, color: color, centeredAt: CGPoint(x: rect.midX, y: rect.midY))
    }
}
