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
        let outline = bounds.insetBy(dx: 0.5, dy: 0.5)
        let path = NSBezierPath(
            roundedRect: outline, xRadius: MonthMetrics.cornerRadius, yRadius: MonthMetrics.cornerRadius)
        NSColor.controlBackgroundColor.setFill()
        path.fill()
        NSColor.separatorColor.setStroke()
        path.stroke()
    }

    private func drawTitle() {
        let title = NSAttributedString(
            string: grid.title,
            attributes: [
                .font: NSFont.systemFont(ofSize: MonthMetrics.textSize, weight: .semibold),
                .foregroundColor: NSColor.labelColor,
            ])
        let size = title.size()
        let leading = MonthMetrics.padding + MonthMetrics.titleInset
        let x = isRightToLeft ? bounds.maxX - leading - size.width : leading
        title.draw(at: CGPoint(x: x, y: MonthMetrics.padding + (MonthMetrics.headerHeight - size.height) / 2))
    }

    private func drawNavigation() {
        NSColor.secondaryLabelColor.set()
        for control in MonthNavigationControl.allCases {
            let rect = navigationRect(control)
            let center = CGPoint(x: rect.midX, y: rect.midY)
            switch control {
            case .today:
                let radius: CGFloat = 3
                NSBezierPath(
                    ovalIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
                ).fill()
            case .previous, .next:
                // The previous month lies toward the leading edge.
                let pointsLeft = (control == .previous) != isRightToLeft
                drawChevron(at: center, pointsLeft: pointsLeft)
            }
        }
    }

    private func drawChevron(at center: CGPoint, pointsLeft: Bool) {
        let halfWidth: CGFloat = 2.5
        let halfHeight: CGFloat = 4.5
        let direction: CGFloat = pointsLeft ? 1 : -1
        let path = NSBezierPath()
        path.move(to: CGPoint(x: center.x + halfWidth * direction, y: center.y - halfHeight))
        path.line(to: CGPoint(x: center.x - halfWidth * direction, y: center.y))
        path.line(to: CGPoint(x: center.x + halfWidth * direction, y: center.y + halfHeight))
        path.lineWidth = 1.6
        path.lineCapStyle = .round
        path.lineJoinStyle = .round
        path.stroke()
    }

    private func drawWeekdays() {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: MonthMetrics.weekdayTextSize, weight: .medium),
            .foregroundColor: NSColor.secondaryLabelColor,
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
        NSColor.controlAccentColor.withAlphaComponent(MonthMetrics.rangeBandAlpha).setFill()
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
        var color = day.isInDisplayedMonth ? NSColor.labelColor : NSColor.tertiaryLabelColor
        var weight = NSFont.Weight.regular
        if isEnd {
            NSColor.controlAccentColor.setFill()
            NSBezierPath(ovalIn: markRect(at: index)).fill()
            color = .white
            weight = .semibold
        } else if day.isToday {
            color = .controlAccentColor
            weight = .bold
        }
        if !day.isSelectable {
            color = isEnd ? color : NSColor.tertiaryLabelColor.withAlphaComponent(MonthMetrics.outOfRangeAlpha)
        }
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: MonthMetrics.textSize, weight: weight),
            .foregroundColor: color,
        ]
        draw(day.label, attributes: attributes, centeredIn: dayRect(at: index))
    }

    private func draw(_ text: String, attributes: [NSAttributedString.Key: Any], centeredIn rect: CGRect) {
        let string = NSAttributedString(string: text, attributes: attributes)
        let size = string.size()
        string.draw(at: CGPoint(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2))
    }
}
