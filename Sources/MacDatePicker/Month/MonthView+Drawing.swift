import AppKit
import MacDatePickerKit

extension MonthView {
    override func draw(_ dirtyRect: NSRect) {
        drawSurface()
        drawTitle()
        drawNavigation()
        drawWeekdays()
        drawRangeBands()
        for index in grid.days.indices { drawDay(at: index) }
    }

    private func drawSurface() {
        guard isBezeled else { return }
        NSBezierPath(roundedRect: outlineRect, xRadius: MonthMetrics.cornerRadius, yRadius: MonthMetrics.cornerRadius)
            .drawAsSurface()
    }

    private func drawTitle() {
        let title = NSAttributedString(
            string: grid.title,
            attributes: [.font: PickerStyle.Font.title, .foregroundColor: PickerStyle.Color.text])
        let size = title.size()
        let leading = MonthMetrics.padding + MonthMetrics.titleInset
        let x = isRightToLeft ? bounds.maxX - leading - size.width : leading
        title.draw(at: CGPoint(x: x, y: MonthMetrics.padding + (MonthMetrics.headerHeight - size.height) / 2))
    }

    /// The arrows and the dot are system symbols, so their weight and size follow the system.
    private func drawNavigation() {
        let configuration = PickerStyle.Font.glyph.applying(
            NSImage.SymbolConfiguration(paletteColors: [PickerStyle.Color.secondaryText]))
        for control in MonthNavigationControl.allCases {
            let name = control.symbolName(rightToLeft: isRightToLeft)
            guard
                let symbol = NSImage(systemSymbolName: name, accessibilityDescription: nil)?
                    .withSymbolConfiguration(configuration)
            else { continue }
            let rect = navigationRect(control)
            let size = symbol.size
            let target = CGRect(
                x: rect.midX - size.width / 2, y: rect.midY - size.height / 2, width: size.width, height: size.height)
            symbol.draw(
                in: target, from: .zero, operation: .sourceOver, fraction: PickerStyle.Opacity.enabled,
                respectFlipped: true, hints: nil)
        }
    }

    private func drawWeekdays() {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: PickerStyle.Font.weekday,
            .foregroundColor: PickerStyle.Color.secondaryText,
        ]
        for (column, symbol) in grid.weekdaySymbols.enumerated() {
            let rect = CGRect(
                x: columnX(column), y: MonthMetrics.weekdayTop, width: MonthMetrics.cell,
                height: MonthMetrics.weekdayHeight)
            draw(symbol, attributes: attributes, centeredIn: rect)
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

    private func drawDay(at index: Int) {
        let day = grid.days[index]
        let isEnd = day.rangePosition != nil && day.rangePosition != .middle
        var color = day.isInDisplayedMonth ? PickerStyle.Color.text : PickerStyle.Color.quietText
        var font = PickerStyle.Font.day
        if !day.isSelectable { color = PickerStyle.Color.unavailableText }
        if isEnd {
            PickerStyle.Color.accent.setFill()
            NSBezierPath(ovalIn: markRect(at: index)).fill()
            color = PickerStyle.Color.onAccent
            font = PickerStyle.Font.selectedDay
        } else if day.isToday {
            color = PickerStyle.Color.accent
            font = PickerStyle.Font.today
        }
        draw(day.label, attributes: [.font: font, .foregroundColor: color], centeredIn: dayRect(at: index))
    }

    private func draw(_ text: String, attributes: [NSAttributedString.Key: Any], centeredIn rect: CGRect) {
        let string = NSAttributedString(string: text, attributes: attributes)
        let size = string.size()
        string.draw(at: CGPoint(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2))
    }
}
