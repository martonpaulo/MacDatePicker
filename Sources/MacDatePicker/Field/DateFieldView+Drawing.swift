import AppKit
import MacDatePickerKit

/// One run of a segment's text where it is drawn: its left edge and its width.
struct TextRun: Equatable {
    let text: String
    let x: CGFloat
    let width: CGFloat

    var maxX: CGFloat { x + width }
}

extension DateFieldView {
    override func draw(_ dirtyRect: NSRect) {
        drawFrame()
        let rects = segmentRects()
        let marked = marksSelection ? selectedPart : nil
        // The mark is wider than its segment, so it is drawn under the text of every segment.
        if let marked, let rect = markRect(of: marked) { drawMark(in: rect) }
        for (index, segment) in source.segments.enumerated() {
            let rect = rects[index]
            // With no date the fixed text is quiet too, so the field reads as one placeholder.
            let isQuiet = source.isEmpty && entry?.field != segment.field
            var color = isQuiet ? PickerStyle.Color.placeholderText : look.textColor
            if let part = segment.field, part == marked { color = PickerStyle.Color.onAccent }
            // As the native field: the line stands on a whole pixel, its baseline the font's
            // whole ascent under the top of the line (#144, #145).
            let baseline = rect.minY + font.ascender.rounded(.up)
            for run in textRuns(of: segment, at: index, in: rect) {
                draw(run.text, font: font, color: color, startingAt: run.x, baseline: baseline)
            }
        }
    }

    /// Where the text of a segment is drawn inside the segment's rectangle.
    ///
    /// A text stays beside the segment it is read with, so no room opens before the separator
    /// that follows a short number or a short word. The placeholder of a number has one mark in
    /// the place of each digit, so a field with no date has its marks where the digits would be.
    /// The placeholder of a word is one group in the middle of the word's place, so the
    /// separator beside it stays clear and the group reads as a segment of its own.
    func textRuns(of segment: DateFieldSegments.Segment, at index: Int, in rect: CGRect) -> [TextRun] {
        let text = text(of: segment)
        let width = width(of: text, font: font)
        guard showsPlaceholder(in: segment), !text.isEmpty else {
            // A fixed text starts at the left edge of its rectangle, which is up to a pixel wider
            // than the text, as on the native field (#145).
            let endsAtRightEdge = segment.field != nil && textEndsAtRightEdge(at: index)
            return [TextRun(text: text, x: endsAtRightEdge ? rect.maxX - width : rect.minX, width: width)]
        }
        guard segment.text.allSatisfy(\.isNumber) else {
            return [TextRun(text: text, x: rect.midX - width / 2, width: width)]
        }
        let cell = rect.width / CGFloat(text.count)
        return text.enumerated().map { place, mark in
            let mark = String(mark)
            let width = self.width(of: mark, font: font)
            return TextRun(text: mark, x: rect.minX + cell * CGFloat(place) + (cell - width) / 2, width: width)
        }
    }

    /// The text a segment shows: the digits being typed into it, its part of the date, or its
    /// placeholder while the field holds no date.
    func text(of segment: DateFieldSegments.Segment) -> String {
        if let entry, entry.field == segment.field { return source.text(of: entry) }
        guard let part = segment.field, showsPlaceholder(in: segment) else { return segment.text }
        return source.placeholder(of: part)
    }

    /// Whether a segment shows its placeholder: an editable segment of a field with no date,
    /// unless digits are being typed into it.
    private func showsPlaceholder(in segment: DateFieldSegments.Segment) -> Bool {
        source.isEmpty && segment.field != nil && entry?.field != segment.field
    }

    /// The bezel owns the fill. Without it, the background and the border are drawn only when
    /// asked for, to the corners, as natively.
    private func drawFrame() {
        if look.isBezeled {
            let dark = effectiveAppearance.isDark
            // The outline stands on the window, outside the fill, as around a native text field.
            PickerStyle.Color.fieldSurface(dark: dark).setFill()
            boxPath.fill()
            strokeOutline(
                outlinePath, color: PickerStyle.Color.fieldOutline(dark: dark, highContrast: increasesContrast))
            return
        }
        if look.drawsBackground {
            look.backgroundColor.setFill()
            bounds.fill()
        }
        if look.isBordered {
            strokeOutline(NSBezierPath(rect: outlineRect))
        }
    }

    private func drawMark(in rect: CGRect) {
        PickerStyle.Color.segmentMark(tint).setFill()
        NSBezierPath(
            roundedRect: rect,
            xRadius: FieldMetrics.segmentRadius, yRadius: FieldMetrics.segmentRadius
        ).fill()
    }
}
