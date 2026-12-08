import AppKit
import MacDatePickerKit

extension DateFieldView {
    override func draw(_ dirtyRect: NSRect) {
        drawFrame()
        let rects = segmentRects()
        let marked = marksSelection ? selectedPart : nil
        for (index, segment) in segments.segments.enumerated() {
            let rect = rects[index]
            var color = look.textColor
            if let part = segment.field, part == marked {
                drawMark(in: rect)
                color = PickerStyle.Color.onAccent
            }
            draw(text(of: segment), color: color, in: rect)
        }
    }

    /// A number ends at the right edge of its segment, so a short one stays beside the text that
    /// follows it. A word, such as a month's name, is centred.
    private func draw(_ text: String, color: NSColor, in rect: CGRect) {
        guard text.allSatisfy(\.isNumber) else {
            return draw(text, font: font, color: color, centeredAt: CGPoint(x: rect.midX, y: rect.midY))
        }
        draw(text, font: font, color: color, startingAt: rect.maxX - width(of: text, font: font), centerY: rect.midY)
    }

    /// The text a segment shows: the digits being typed into it, or its part of the date.
    func text(of segment: DateFieldSegments.Segment) -> String {
        guard let entry, entry.field == segment.field else { return segment.text }
        return editing.text(of: entry)
    }

    /// The bezel owns the fill. Without it, the background and the border are drawn only when
    /// asked for, to the corners, as natively.
    private func drawFrame() {
        if look.isBezeled {
            framePath.drawAsSurface()
            return
        }
        if look.drawsBackground {
            look.backgroundColor.setFill()
            bounds.fill()
        }
        if look.isBordered {
            PickerStyle.Color.outline.setStroke()
            let border = NSBezierPath(rect: outlineRect)
            border.lineWidth = PickerStyle.Stroke.outline
            border.stroke()
        }
    }

    private func drawMark(in rect: CGRect) {
        PickerStyle.Color.accent.setFill()
        NSBezierPath(
            roundedRect: backingAlignedRect(rect, options: .alignAllEdgesNearest),
            xRadius: FieldMetrics.segmentRadius, yRadius: FieldMetrics.segmentRadius
        ).fill()
    }
}
