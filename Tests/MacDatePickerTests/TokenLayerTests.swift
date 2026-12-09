import Foundation
import Testing

/// The control's views take every number, colour and font from the token layer
/// (`Sources/MacDatePicker/Tokens`). These tests read the sources and fail on a literal outside it.
@Suite struct TokenLayerTests {
    private static let sources = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Sources/MacDatePicker")

    /// Zero, one and two only count, halve and double.
    private static let plain: Set<String> = ["0", "1", "2"]

    /// A number that is not part of a name, of a member such as `.0`, or of a closure's `$0`: a
    /// hexadecimal, octal or binary one, or a decimal one with `_` between its digits and an
    /// exponent.
    private static let number =
        #"(?<![A-Za-z_.$\d])(?:0[xob][0-9A-Fa-f_]+|\d[\d_]*(?:\.\d[\d_]*)?(?:[eE][-+]?\d+)?)"#

    /// A colour or a font of AppKit or SwiftUI named in place, or an opacity given to one. The
    /// accent colour of SwiftUI is read only to tell a tint from it, as the system resolves it.
    private static let colourOrFont = [
        #"NSColor[.(]"#, #"NSFont[.(]"#, #"\.systemFont\("#, #"[:=]\s*\.[a-z]\w*Color\b"#,
        #"\.withAlphaComponent\("#, #"(?<![.\w])Color(?:\(|\.(?!accentColor\b)[a-z])"#,
        #"(?<![.\w])Font[.(]"#, #"\.font\("#, #"\.foreground(?:Color|Style)\("#, #"\.opacity\("#,
    ]

    /// The code of a line: its strings blanked first, so a `//` inside a string cuts nothing, then
    /// its comment cut.
    static func code(of line: String) -> String {
        var code = line.replacing(/"(?:[^"\\]|\\.)*"/, with: "\"\"")
        if let comment = code.range(of: "//") { code = String(code[..<comment.lowerBound]) }
        return code
    }

    /// The parts of a line's code that match a pattern.
    private static func matches(of pattern: String, in code: String) throws -> [String] {
        let text = code as NSString
        return try NSRegularExpression(pattern: pattern)
            .matches(in: code, range: NSRange(location: 0, length: text.length))
            .map { text.substring(with: $0.range) }
    }

    /// The numbers with no name in a line's code.
    static func numbers(in code: String) throws -> [String] {
        try matches(of: number, in: code).filter { !plain.contains($0) }
    }

    /// Whether a line's code names a colour or a font of its own.
    static func namesAColourOrAFont(_ code: String) throws -> Bool {
        try colourOrFont.contains { try !matches(of: $0, in: code).isEmpty }
    }

    /// Each line of code outside the token layer, without its comment and its strings.
    private static func codeLines() throws -> [(place: String, code: String)] {
        let files = FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil)
        var lines: [(String, String)] = []
        for case let file as URL in try #require(files) where file.pathExtension == "swift" {
            if file.path.contains("/Tokens/") { continue }
            let text = try String(contentsOf: file, encoding: .utf8)
            for (number, line) in text.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
                lines.append(("\(file.lastPathComponent):\(number + 1)", code(of: String(line))))
            }
        }
        return lines
    }

    @Test func noNumberLivesOutsideTheTokenLayer() throws {
        let found = try Self.codeLines().flatMap { line in
            try Self.numbers(in: line.code).map { "\(line.place): \($0)" }
        }

        #expect(found.isEmpty, "A value with no name in the Tokens folder, at \(found)")
    }

    @Test func noColourOrFontLivesOutsideTheTokenLayer() throws {
        let found = try Self.codeLines().filter { try Self.namesAColourOrAFont($0.code) }.map(\.place)

        #expect(found.isEmpty, "Take the colour or the font from PickerStyle: \(found)")
    }

    @Test func theTokenLayerIsRead() throws {
        #expect(try Self.codeLines().count > 300)
    }

    // MARK: The guards on sample lines (#63)

    @Test(arguments: [
        ("let width = 1_000", "1_000"), ("let mask = 0xFF", "0xFF"), ("let bits = 0b1010", "0b1010"),
        ("let scale = 1.5", "1.5"), ("let tiny = 1e-3", "1e-3"), ("view.frame.size.width = 44", "44"),
    ])
    func eachFormOfANumberIsFound(line: String, found: String) throws {
        #expect(try Self.numbers(in: Self.code(of: line)) == [found])
    }

    @Test(arguments: [
        "let pair = point.0", "let first = list.map { $0 + 1 }", "let half = width / 2", "let name = row12",
        "let text = \"3 days\"", "let gap = PickerStyle.Space.gap // 8 points",
    ])
    func aNameAStringOrACommentHoldsNoNumber(line: String) throws {
        #expect(try Self.numbers(in: Self.code(of: line)).isEmpty)
    }

    @Test func aCommentMarkInsideAStringCutsNothing() throws {
        let line = #"let link = "https://www.apple.com", width = 7 // a comment holds 9"#

        #expect(Self.code(of: line) == #"let link = "", width = 7 "#)
        #expect(try Self.numbers(in: Self.code(of: line)) == ["7"])
        #expect(Self.code(of: #"let quote = "a \"b\" // c", size = 3"#) == #"let quote = "", size = 3"#)
    }

    @Test(arguments: [
        "let color = NSColor.red", "let color = NSColor(white: 0.5, alpha: 1)", "var color: NSColor = .labelColor",
        "textColor = .labelColor", "let faded = color.withAlphaComponent(alpha)",
        "let font = NSFont(name: name, size: size)",
        "let font = NSFont.systemFont(ofSize: size)", "let color = Color.red",
        "let color = Color(red: 1, green: 0, blue: 0)",
        "let font = Font.system(size: size)", "Text(word).font(.title)", "Text(word).foregroundStyle(.red)",
        "Text(word).foregroundColor(.red)", "Rectangle().opacity(half)",
    ])
    func eachFormOfAColourOrAFontIsFound(line: String) throws {
        #expect(try Self.namesAColourOrAFont(Self.code(of: line)))
    }

    @Test(arguments: [
        "let color = PickerStyle.Color.text", "let font = PickerStyle.Font.title", "field.textColor = textColor",
        "let accent = Color.accentColor.resolve(in: environment)", "let text = \"NSColor.red\"",
        "let gap = PickerStyle.Space.gap // NSColor.red",
    ])
    func aTokenAStringOrACommentNamesNoColourOrFont(line: String) throws {
        #expect(try !Self.namesAColourOrAFont(Self.code(of: line)))
    }
}
