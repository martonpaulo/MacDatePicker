import AppKit

/// Draws a view of a window that is not shown into a bitmap, on the window's background colour
/// in the window's appearance.
enum DemoBitmap {
    /// The view drawn whole into a bitmap of the given pixels, or `nil` when no bitmap can be made.
    static func draw(_ view: NSView, in window: NSWindow, size: CGSize, pixelsWide: Int, pixelsHigh: Int)
        -> NSBitmapImageRep?
    {
        let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: pixelsWide, pixelsHigh: pixelsHigh, bitsPerSample: 8,
            samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0,
            bitsPerPixel: 0)
        // The size in points comes first, so the context draws at the scale of the bitmap.
        bitmap?.size = size
        guard let page = bitmap, let context = NSGraphicsContext(bitmapImageRep: page) else { return nil }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        window.effectiveAppearance.performAsCurrentDrawingAppearance {
            NSColor.windowBackgroundColor.setFill()
            CGRect(origin: .zero, size: size).fill()
        }
        view.displayIgnoringOpacity(view.bounds, in: context)
        NSGraphicsContext.restoreGraphicsState()
        return page
    }
}
