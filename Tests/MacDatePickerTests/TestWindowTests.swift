import AppKit
import Foundation
import Testing

/// A test never shows a window to the person at the Mac: a window a test orders in is transparent
/// and off every screen, and only `Offscreen.orderInvisibly` orders one in (#84).
@Suite(.serialized) struct TestWindowTests {
    @Test func aWindowOrderedInvisiblyIsOrderedInAndSeenByNobody() {
        let window = Offscreen.window(holding: NSView(frame: CGRect(x: 0, y: 0, width: 50, height: 50)))
        Offscreen.orderInvisibly(window)
        defer { window.orderOut(nil) }

        #expect(window.windowNumber > 0)
        #expect(Offscreen.isInvisible(window), "frame \(window.frame), alpha \(window.alphaValue)")
    }

    /// Each call that orders a window in, in the test sources, is the one inside `orderInvisibly`.
    @Test func noTestOrdersAWindowInAnotherWay() throws {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let calls = ["orderFront(", "orderFrontRegardless(", "makeKeyAndOrderFront(", "orderBack(", "order(.above"]
        var found: [String] = []
        for name in try FileManager.default.contentsOfDirectory(atPath: folder.path) where name.hasSuffix(".swift") {
            let text = try String(contentsOf: folder.appendingPathComponent(name), encoding: .utf8)
            for (number, line) in text.split(separator: "\n", omittingEmptySubsequences: false).enumerated()
            where calls.contains(where: line.contains) && !line.contains("calls") {
                found.append("\(name):\(number + 1)")
            }
        }
        #expect(found == ["Support.swift:\(try Self.orderLine())"], "found \(found)")
    }

    /// The line of `Support.swift` where `orderInvisibly` orders its window in.
    private static func orderLine() throws -> Int {
        let support = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent(
            "Support.swift")
        let lines = try String(contentsOf: support, encoding: .utf8).split(
            separator: "\n", omittingEmptySubsequences: false)
        let index = try #require(lines.firstIndex { $0.contains("window.order" + "FrontRegardless()") })
        return index + 1
    }
}
