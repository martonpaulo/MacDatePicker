import AppKit
import MacDatePickerKit

extension DateFieldView {
    override func draw(_ dirtyRect: NSRect) {
        drawFrame()
        let rects = segmentRects()
        let marked = marksSelection ? selectedPart : nil
        for (index, segment) in segments.segments.enumerated() {
            let rect = rects[index]
            // With no date the fixed text is quiet too, so the field reads as one placeholder.
            let isQuiet = model.isEmpty && entry?.field != segment.field
            var color = isQuiet ? PickerStyle.Color.placeholderText : look.textColor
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

    /// The text a segment shows: the digits being typed into it, its part of the date, or its
    /// placeholder while the field holds no date.
    func text(of segment: DateFieldSegments.Segment) -> String {
        if let entry, entry.field == segment.field { return editing.text(of: entry) }
        guard let part = segment.field, showsPlaceholder(in: segment) else { return segment.text }
        return segments.placeholder(of: part)
    }

    /// Whether a segment shows its placeholder: an editable segment of a field with no date,
    /// unless digits are being typed into it.
    private func showsPlaceholder(in segment: DateFieldSegments.Segment) -> Bool {
        model.isEmpty && segment.field != nil && entry?.field != segment.field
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
        accent.setFill()
        NSBezierPath(
            roundedRect: backingAlignedRect(rect, options: .alignAllEdgesNearest),
            xRadius: FieldMetrics.segmentRadius, yRadius: FieldMetrics.segmentRadius
        ).fill()
    }
}
