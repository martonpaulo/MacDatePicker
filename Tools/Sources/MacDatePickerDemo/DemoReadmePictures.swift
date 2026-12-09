import AppKit
import MacDatePicker

/// Writes the pictures of `README.md`: one tight picture for each case, in the light and in the
/// dark appearance, drawn from the running controls with no window shown, as PNG files with a
/// palette of at most 256 colours
/// ([#1](https://github.com/martonpaulo/MacDatePicker/issues/1)). `make readme-pictures` runs it.
///
/// Every picture has the same settings on every Mac: the appearance is given to the window, never
/// read from the system, with English, the Gregorian calendar and the demo's sample date, unless
/// the case shows a locale. A comparison holds the native control at the left and MacDatePicker
/// at the right; the capabilities hold MacDatePicker alone. A picture is two pixels a point and
/// as wide as the README shows it; controls too wide or too tall for that are drawn smaller.
enum DemoReadmePictures {
    static let flag = "--readme-pictures"

    private enum Text {
        static let native = "Native"
        static let mac = "MacDatePicker"
        static let wrote = "wrote"
        static let failed = "readme pictures failed:"
        static let light = "light"
        static let dark = "dark"
        static let arabic = "ar_SA"
    }

    private enum Metrics {
        static let scale: CGFloat = 2
        static let margin: CGFloat = 12
        static let gap: CGFloat = 32
        static let capabilityGap: CGFloat = 12
        static let spacing: CGFloat = 8
        static let colours = 256
        /// The places of the palette kept for colours that few pixels have.
        static let rareColours = 24
    }

    private struct Failure: Error {
        let reason: String
    }

    /// One control of a picture: what both controls are given, and what MacDatePicker alone is.
    private struct Part {
        var configure: Configure = AppKitCells.graphicalDate
        var extend: Extend = { _ in }
    }

    /// One picture: its file name, the points the README shows it at, the most pixels it may
    /// have, and its controls: one under the other in a comparison, side by side without one.
    private struct Scene {
        let name: String
        let shownWidth: CGFloat
        let pixels: CGSize
        var locale = DemoSettings.localeIdentifiers[0]
        var parts = [Part()]
        var isComparison = true
    }

    private static let gregorian = DemoSettings().calendar

    private static func day(_ day: Int) -> Date {
        gregorian.date(bySetting: .day, value: day, of: DemoData.month(in: gregorian).lowerBound) ?? DemoData.date
    }

    private static let selectedDays = [8, 11, 17, 18, 24]

    private static let scenes: [Scene] = [
        Scene(name: "hero", shownWidth: 640, pixels: CGSize(width: 1280, height: 640)),
        Scene(
            name: "styles", shownWidth: 560, pixels: CGSize(width: 1120, height: 300),
            parts: [
                Part(configure: AppKitCells.field), Part(configure: { $0.datePickerStyle = .textFieldAndStepper }),
            ]),
        Scene(
            name: "clock", shownWidth: 560, pixels: CGSize(width: 1120, height: 600),
            parts: [Part(configure: { $0.datePickerStyle = .clockAndCalendar })]),
        Scene(
            name: "range", shownWidth: 560, pixels: CGSize(width: 1120, height: 560),
            parts: [
                Part(configure: {
                    AppKitCells.graphicalDate($0)
                    $0.datePickerMode = .range
                    $0.timeInterval = DemoData.week(in: gregorian)
                })
            ]),
        Scene(
            name: "right-to-left", shownWidth: 560, pixels: CGSize(width: 1120, height: 560), locale: Text.arabic),
        Scene(
            name: "capabilities", shownWidth: 560, pixels: CGSize(width: 1120, height: 560),
            parts: [
                Part(extend: {
                    $0.selectionKind = .multipleDates
                    $0.selectedDates = Set(
                        selectedDays.map { gregorian.dateComponents([.era, .year, .month, .day], from: day($0)) })
                    $0.dayMark = { DemoData.mark(for: $0, in: gregorian) }
                }),
                Part(extend: { $0.canSelectDate = { !gregorian.isDateInWeekend($0) } }),
                Part(extend: { $0.allowsMonthYearJump = true }),
            ], isComparison: false),
    ]

    static func run(folder: String) -> Int32 {
        do {
            try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
            for scene in scenes {
                for (look, name) in [(NSAppearance.Name.aqua, Text.light), (.darkAqua, Text.dark)] {
                    try write(scene, look: look, to: "\(folder)/\(scene.name)-\(name).png")
                }
            }
            return EXIT_SUCCESS
        } catch {
            say("\(Text.failed) \(error)")
            return EXIT_FAILURE
        }
    }

    private static func say(_ line: String) {
        FileHandle.standardOutput.write(Data("\(line)\n".utf8))
    }

    private static func stack(_ views: [NSView], _ orientation: NSUserInterfaceLayoutOrientation, _ spacing: CGFloat)
        -> NSStackView
    {
        let stack = NSStackView(views: views)
        stack.orientation = orientation
        stack.alignment = orientation == .vertical ? .centerX : .top
        stack.spacing = spacing
        return stack
    }

    /// The controls of one side of a scene.
    private static func side(_ scene: Scene, native: Bool, settings: DemoSettings) -> NSView {
        let cells = AppKitCells(settings: settings)
        let controls: [NSView] = scene.parts.map { part in
            let control: NSControl =
                native ? cells.native(part.configure) : cells.mac(part.configure, extend: part.extend)
            control.userInterfaceLayoutDirection = settings.appKitDirection
            return control
        }
        guard scene.isComparison else { return stack(controls, .horizontal, Metrics.capabilityGap) }
        let title = AppKitCells.label(native ? Text.native : Text.mac, style: .headline, color: .secondaryLabelColor)
        return stack([title, stack(controls, .vertical, Metrics.spacing)], .vertical, Metrics.spacing)
    }

    private static func write(_ scene: Scene, look: NSAppearance.Name, to file: String) throws {
        var settings = DemoSettings()
        settings.localeIdentifier = scene.locale
        let sides =
            scene.isComparison
            ? [side(scene, native: true, settings: settings), side(scene, native: false, settings: settings)]
            : [side(scene, native: false, settings: settings)]
        let row = stack(sides, .horizontal, Metrics.gap)
        row.translatesAutoresizingMaskIntoConstraints = false
        // As wide as the README shows it, or as wide as its controls need when that is more.
        let width = max(scene.shownWidth, (row.fittingSize.width + Metrics.margin * 2).rounded(.up))
        let content = NSView()
        content.addSubview(row)
        NSLayoutConstraint.activate([
            content.widthAnchor.constraint(equalToConstant: width),
            row.centerXAnchor.constraint(equalTo: content.centerXAnchor),
            row.topAnchor.constraint(equalTo: content.topAnchor, constant: Metrics.margin),
            row.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -Metrics.margin),
        ])
        let window = NSWindow(contentRect: .zero, styleMask: [.titled], backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: look)
        window.contentView = content
        window.setContentSize(content.fittingSize)
        window.layoutIfNeeded()
        let size = CGSize(width: content.bounds.width, height: content.bounds.height.rounded(.up))
        guard size.width == width, row.frame.minX >= Metrics.margin else {
            throw Failure(reason: "\(file): \(size), the controls at \(row.frame)")
        }
        // Two pixels a point, or fewer where the picture would pass its most pixels.
        let scale = min(Metrics.scale, scene.pixels.width / size.width, scene.pixels.height / size.height)
        let pixelsWide = Int((size.width * scale).rounded(.down))
        let pixelsHigh = Int((size.height * scale).rounded(.down))
        guard
            let page = DemoBitmap.draw(
                content, in: window, size: size, pixelsWide: pixelsWide, pixelsHigh: pixelsHigh)
        else { throw Failure(reason: file) }
        if CommandLine.arguments.contains(plainFlag), let data = page.representation(using: .png, properties: [:]) {
            try data.write(to: URL(fileURLWithPath: file + plainSuffix))
        }
        let colours = try writeWithPalette(page, to: file)
        say("\(Text.wrote) \(file) \(pixelsWide) x \(pixelsHigh), \(colours) colours")
    }

    /// With it, each picture is also written as a plain PNG beside the kept file, to compare bytes.
    private static let plainFlag = "--plain-too"
    private static let plainSuffix = ".plain.png"

    /// Writes a picture as a PNG with a palette: its most frequent colours, at most 256, and
    /// every other pixel in the nearest of them, with no dithering, which would blur the text.
    /// Returns how many colours the picture had.
    private static func writeWithPalette(_ page: NSBitmapImageRep, to file: String) throws -> Int {
        guard let data = page.bitmapData else { throw Failure(reason: file) }
        var pixels = [UInt32](repeating: 0, count: page.pixelsWide * page.pixelsHigh)
        var frequency: [UInt32: Int] = [:]
        for row in 0..<page.pixelsHigh {
            for column in 0..<page.pixelsWide {
                let pixel = data + row * page.bytesPerRow + column * page.samplesPerPixel
                let colour = UInt32(pixel[0]) << 16 | UInt32(pixel[1]) << 8 | UInt32(pixel[2])
                pixels[row * page.pixelsWide + column] = colour
                frequency[colour, default: 0] += 1
            }
        }
        func channels(_ colour: UInt32) -> [Int] {
            [Int(colour >> 16 & 0xFF), Int(colour >> 8 & 0xFF), Int(colour & 0xFF)]
        }
        func distance(_ one: [Int], _ other: [Int]) -> Int {
            zip(one, other).reduce(0) { $0 + ($1.0 - $1.1) * ($1.0 - $1.1) }
        }
        // The most frequent first; the colour's number breaks a tie, so every run writes the same file.
        let ranked = frequency.sorted { ($0.value, $1.key) > ($1.value, $0.key) }.map(\.key)
        var table = ranked.prefix(Metrics.colours - Metrics.rareColours).map(channels)
        // Then the colours farthest from every one chosen, so a small mark keeps its own colour.
        var rest = ranked.dropFirst(table.count).map(channels)
        var gaps = rest.map { colour in table.map { distance($0, colour) }.min() ?? 0 }
        while table.count < Metrics.colours, let farthest = gaps.indices.max(by: { gaps[$0] < gaps[$1] }),
            gaps[farthest] > 0
        {
            let chosen = rest.remove(at: farthest)
            gaps.remove(at: farthest)
            table.append(chosen)
            for place in rest.indices { gaps[place] = min(gaps[place], distance(rest[place], chosen)) }
        }
        var index: [UInt32: UInt8] = [:]
        for colour in frequency.keys {
            let wanted = channels(colour)
            index[colour] = UInt8(table.indices.min { distance(table[$0], wanted) < distance(table[$1], wanted) } ?? 0)
        }
        let indexed = pixels.map { index[$0] ?? 0 }
        let bytes = table.flatMap { $0.map { UInt8($0) } }
        guard
            let space = CGColorSpace(
                indexedBaseSpace: CGColorSpaceCreateDeviceRGB(), last: table.count - 1, colorTable: bytes),
            let provider = CGDataProvider(data: Data(indexed) as CFData),
            let image = CGImage(
                width: page.pixelsWide, height: page.pixelsHigh, bitsPerComponent: 8, bitsPerPixel: 8,
                bytesPerRow: page.pixelsWide, space: space, bitmapInfo: CGBitmapInfo(rawValue: 0), provider: provider,
                decode: nil, shouldInterpolate: false, intent: .defaultIntent),
            let destination = CGImageDestinationCreateWithURL(
                URL(fileURLWithPath: file) as CFURL, "public.png" as CFString, 1, nil)
        else { throw Failure(reason: file) }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { throw Failure(reason: file) }
        return frequency.count
    }
}
