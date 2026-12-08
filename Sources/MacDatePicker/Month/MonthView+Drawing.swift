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
        // The numbers make room for marks only while the app gives marks.
        let lift = dayRules.mark == nil ? 0 : MonthMetrics.markedNumberLift
        for index in grid.days.indices { drawDay(at: index, fonts: fonts, lift: lift) }
    }

    private func drawSurface() {
        guard isBezeled else { return }
        NSBezierPath(roundedRect: outlineRect, xRadius: MonthMetrics.cornerRadius, yRadius: MonthMetrics.cornerRadius)
            .drawAsSurface()
    }

    private func drawTitle() {
        let rect = titleRect
        draw(
            grid.title, font: PickerStyle.Font.title, color: PickerStyle.Color.text, startingAt: rect.minX,
            centerY: rect.midY)
        guard model.jumps else { return }
        let offset = MonthMetrics.jumpSymbolGap + MonthMetrics.jumpSymbolWidth / 2
        draw(
            symbol: MonthMetrics.jumpSymbol, color: accent,
            centeredAt: CGPoint(x: isRightToLeft ? rect.minX - offset : rect.maxX + offset, y: rect.midY))
    }

    /// The arrows and the dot are system symbols in the tint, buttons as in the iPad's date
    /// controls (#87); their weight and size follow the system. An arrow with no month to go to
    /// takes the colour of an unavailable day, as it is reported disabled (#59).
    private func drawNavigation() {
        let months = MonthNavigation(displaying: model.displayedMonth, allowed: model.allowed, calendar: model.calendar)
        for control in MonthNavigationControl.allCases {
            let rect = navigationRect(control)
            let available =
                switch control {
                case .previous: months.previous != nil
                case .next: months.next != nil
                case .today: true
                }
            draw(
                symbol: control.symbolName(rightToLeft: isRightToLeft),
                configuration: control == .today ? PickerStyle.Font.glyph : PickerStyle.Font.navigationGlyph,
                color: available ? accent : PickerStyle.Color.unavailableText,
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

    /// One rounded band per week row, from the first to the last selected day of that row, with an
    /// outline in the accent colour under Increase Contrast (#96).
    private func drawRangeBands() {
        let outline = PickerStyle.Stroke.rangeBandHighContrast
        for row in 0..<MonthMetrics.weeks {
            let start = row * MonthGrid.daysPerWeek
            let selected = (start..<start + MonthGrid.daysPerWeek).filter {
                let position = grid.days[$0].rangePosition
                return position != nil && position != .single
            }
            guard let first = selected.first, let last = selected.last else { continue }
            let band = markRect(at: first).union(markRect(at: last))
            let radius = MonthMetrics.mark / 2
            PickerStyle.Color.rangeBand(tint).setFill()
            NSBezierPath(roundedRect: band, xRadius: radius, yRadius: radius).fill()
            guard increasesContrast else { continue }
            let edge = band.insetBy(dx: outline / 2, dy: outline / 2)
            let path = NSBezierPath(roundedRect: edge, xRadius: radius - outline / 2, yRadius: radius - outline / 2)
            path.lineWidth = outline
            accent.setStroke()
            path.stroke()
        }
    }

    private func drawDay(at index: Int, fonts: DayFonts, lift: CGFloat) {
        let day = grid.days[index]
        let isEnd = day.rangePosition != nil && day.rangePosition != .middle
        var color = day.isInDisplayedMonth ? PickerStyle.Color.text : PickerStyle.Color.quietText
        var font = fonts.day
        if !day.isSelectable { color = PickerStyle.Color.unavailableText }
        if isEnd {
            accent.setFill()
            NSBezierPath(ovalIn: markRect(at: index)).fill()
            color = PickerStyle.Color.onAccent
            font = fonts.selected
        } else if day.isToday {
            // As `UICalendarView` draws it: a light circle of the tint behind a number in the text
            // colour, which keeps 4.5:1 with any tint (#105). A refused today stays dimmed.
            PickerStyle.Color.todayCircle(tint).setFill()
            NSBezierPath(ovalIn: markRect(at: index)).fill()
            if day.isSelectable { color = PickerStyle.Color.text }
            font = fonts.today
        }
        let rect = dayRect(at: index)
        draw(day.label, font: font, color: color, centeredAt: CGPoint(x: rect.midX, y: rect.midY - lift))
        if let kind = day.mark, case let mark?? = marks[day.date] {
            draw(mark, kind, color: isEnd ? color : mark.color ?? PickerStyle.Color.mark, under: rect)
        }
    }

    /// Draws a day's mark under its number. Nothing is measured or made: a dot is one oval, and a
    /// template image is tinted in a layer of its own.
    private func draw(_ mark: MacDatePickerMark, _ kind: MonthGrid.Day.Mark, color: NSColor, under day: CGRect) {
        let center = CGPoint(x: day.midX, y: day.maxY - MonthMetrics.markInset)
        func box(_ size: CGSize) -> CGRect {
            CGRect(x: center.x - size.width / 2, y: center.y - size.height / 2, width: size.width, height: size.height)
        }
        guard kind == .image, let image = mark.image, let context = NSGraphicsContext.current?.cgContext else {
            let side = MonthMetrics.dotMarks[mark.size.rawValue]
            color.setFill()
            return NSBezierPath(ovalIn: box(CGSize(width: side, height: side))).fill()
        }
        let longer = max(image.size.width, image.size.height, 1)
        let scale = MonthMetrics.imageMarks[mark.size.rawValue] / longer
        let target = box(CGSize(width: image.size.width * scale, height: image.size.height * scale))
        context.beginTransparencyLayer(auxiliaryInfo: nil)
        image.draw(
            in: target, from: .zero, operation: .sourceOver, fraction: PickerStyle.Opacity.enabled,
            respectFlipped: true, hints: nil)
        if image.isTemplate {
            color.setFill()
            target.fill(using: .sourceIn)
        }
        context.endTransparencyLayer()
    }
}
