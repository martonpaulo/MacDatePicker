import Foundation
import Testing

/// The control's views take every number, colour and font from the token layer
/// (`Sources/MacDatePicker/Tokens`). These tests read the sources and fail on a literal outside it.
@Suite struct TokenLayerTests {
    private static let sources = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Sources/MacDatePicker")

    /// Each line of code outside the token layer, without its comment and its strings.
    private static func codeLines() throws -> [(place: String, code: String)] {
        let files = FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil)
        var lines: [(String, String)] = []
        for case let file as URL in try #require(files) where file.pathExtension == "swift" {
            if file.path.contains("/Tokens/") { continue }
            let text = try String(contentsOf: file, encoding: .utf8)
            for (number, line) in text.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
                var code = String(line)
                if let comment = code.range(of: "//") { code = String(code[..<comment.lowerBound]) }
                code = code.replacing(/"[^"]*"/, with: "\"\"")
                lines.append(("\(file.lastPathComponent):\(number + 1)", code))
            }
        }
        return lines
    }

    @Test func noNumberLivesOutsideTheTokenLayer() throws {
        // Zero, one and two only count, halve and double.
        let plain: Set<String> = ["0", "1", "2"]
        // A number that is not part of a name, of a member such as `.0`, or of a closure's `$0`.
        let number = try NSRegularExpression(pattern: #"(?<![A-Za-z_.$\d])\d+(\.\d+)?"#)
        let found = try Self.codeLines().flatMap { line in
            let code = line.code as NSString
            return number.matches(in: line.code, range: NSRange(location: 0, length: code.length))
                .map { code.substring(with: $0.range) }
                .filter { !plain.contains($0) }
                .map { "\(line.place): \($0)" }
        }

        #expect(found.isEmpty, "A value with no name in the Tokens folder, at \(found)")
    }

    @Test func noColourOrFontLivesOutsideTheTokenLayer() throws {
        let literal = /NSColor\.[a-z]|NSFont\.[a-z]|NSColor\(|\.systemFont\(|: \.[a-z]+Color\b/
        let found = try Self.codeLines().filter { $0.code.contains(literal) }.map(\.place)

        #expect(found.isEmpty, "Take the colour or the font from PickerStyle: \(found)")
    }

    @Test func theTokenLayerIsRead() throws {
        #expect(try Self.codeLines().count > 300)
    }
}
