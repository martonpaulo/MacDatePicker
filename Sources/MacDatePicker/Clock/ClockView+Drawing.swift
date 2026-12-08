import AppKit
import MacDatePickerKit

extension ClockView {
    override func draw(_ dirtyRect: NSRect) {
        drawFace()
        drawTicks()
        drawNumerals()
        drawDayPeriod()
        drawHand(ClockMetrics.hourHand, angle: face.hourAngle, color: PickerStyle.Color.text)
        drawHand(ClockMetrics.minuteHand, angle: face.minuteAngle, color: PickerStyle.Color.text)
        if let angle = face.secondAngle {
            drawHand(ClockMetrics.secondHand, angle: angle, color: PickerStyle.Color.secondsHand)
        }
        PickerStyle.Color.accent.setFill()
        let hub = ClockMetrics.hubRadius
        NSBezierPath(ovalIn: CGRect(x: center.x - hub, y: center.y - hub, width: hub * 2, height: hub * 2)).fill()
    }

    private func drawFace() {
        guard isBezeled else { return }
        let path = NSBezierPath(ovalIn: outlineRect)
        path.drawAsSurface()
    }

    /// One mark for each minute between the hour numerals.
    private func drawTicks() {
        PickerStyle.Color.quietText.setStroke()
        let path = NSBezierPath()
        for tick in 0..<ClockMetrics.ticks where !tick.isMultiple(of: ClockMetrics.ticksPerNumeral) {
            let angle = Double(tick) / Double(ClockMetrics.ticks) * PickerPrimitive.Turn.full
            path.move(to: point(atAngle: angle, distance: ClockMetrics.radius - ClockMetrics.tickOuterInset))
            path.line(to: point(atAngle: angle, distance: ClockMetrics.radius - ClockMetrics.tickInnerInset))
        }
        path.lineWidth = ClockMetrics.tickWidth
        path.lineCapStyle = .round
        path.stroke()
    }

    private func drawNumerals() {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: PickerStyle.Font.numeral,
            .foregroundColor: PickerStyle.Color.text,
        ]
        for (index, numeral) in face.hourNumerals.enumerated() {
            let angle = Double(index) / Double(ClockFace.hourCount) * PickerPrimitive.Turn.full
            draw(
                numeral, attributes: attributes,
                centeredAt: point(atAngle: angle, distance: ClockMetrics.radius - ClockMetrics.numeralInset))
        }
    }

    private func drawDayPeriod() {
        guard let symbol = face.dayPeriodSymbol else { return }
        let attributes: [NSAttributedString.Key: Any] = [
            .font: PickerStyle.Font.dayPeriod,
            .foregroundColor: PickerStyle.Color.secondaryText,
        ]
        draw(symbol, attributes: attributes, centeredAt: CGPoint(x: dayPeriodRect.midX, y: dayPeriodRect.midY))
    }

    private func drawHand(_ hand: ClockMetrics.Hand, angle: Double, color: NSColor) {
        let path = NSBezierPath()
        path.move(to: point(atAngle: angle + PickerPrimitive.Turn.half, distance: hand.tail))
        path.line(to: point(atAngle: angle, distance: hand.length))
        path.lineWidth = hand.width
        path.lineCapStyle = .round
        color.setStroke()
        path.stroke()
    }

    private func draw(_ text: String, attributes: [NSAttributedString.Key: Any], centeredAt point: CGPoint) {
        let string = NSAttributedString(string: text, attributes: attributes)
        let size = string.size()
        string.draw(at: CGPoint(x: point.x - size.width / 2, y: point.y - size.height / 2))
    }
}
