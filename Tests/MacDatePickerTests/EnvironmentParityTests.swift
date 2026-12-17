import AppKit
import SwiftUI
import Testing

@testable import MacDatePicker

/// Environment parity, as `docs/product.md` promises it: under each SwiftUI environment value and
/// modifier kept as a promise, `MacDatePicker` reports what SwiftUI's `DatePicker` beside it
/// reports, its size aside, and each value is followed or ignored by both (#58). The size of a
/// text style is that of the native text field, held by `NativeInputLookTests` (#188). The pickers are hosted in a
/// window that is never shown; the locale, the time zone and the colour scheme are pinned, so
/// the Mac's own settings change nothing.
@Suite struct EnvironmentParityTests {
    /// What the AppKit view of a hosted picker reports.
    struct Report: Equatable, CustomStringConvertible {
        var fittingSize: CGSize
        var fontSize: CGFloat?
        var isEnabled: Bool
        var isDark: Bool
        var acceptsFirstResponder: Bool
        /// The size SwiftUI gives the whole view, its label included.
        var hostSize: CGSize

        /// The report without the size of the whole view.
        var picker: Report {
            var report = self
            report.hostSize = .zero
            return report
        }

        /// The report without any size.
        var settings: Report {
            var report = picker
            report.fittingSize = .zero
            return report
        }

        var description: String {
            "fitting \(fittingSize), font \(fontSize ?? 0), enabled \(isEnabled), dark \(isDark), "
                + "first responder \(acceptsFirstResponder), host \(hostSize)"
        }
    }

    /// One environment value or modifier, and whether the native picker reacts to it.
    nonisolated struct Value: CustomTestStringConvertible, Sendable {
        var name: String
        var isFollowed: Bool
        var apply: @MainActor @Sendable (AnyView) -> AnyView

        var testDescription: String { name }
    }

    nonisolated static let values: [Value] = [
        Value(name: "controlSize mini", isFollowed: true) { AnyView($0.controlSize(.mini)) },
        Value(name: "controlSize small", isFollowed: true) { AnyView($0.controlSize(.small)) },
        Value(name: "controlSize large", isFollowed: true) { AnyView($0.controlSize(.large)) },
        Value(name: "controlSize extraLarge", isFollowed: true) { AnyView($0.controlSize(.extraLarge)) },
        Value(name: "disabled", isFollowed: true) { AnyView($0.disabled(true)) },
        Value(name: "colorScheme dark", isFollowed: true) { AnyView($0.environment(\.colorScheme, .dark)) },
        Value(name: "labelsHidden", isFollowed: true) { AnyView($0.labelsHidden()) },
        Value(name: "font of 30 points", isFollowed: false) { AnyView($0.font(.system(size: 30))) },
        Value(name: "font caption", isFollowed: false) { AnyView($0.font(.caption)) },
        Value(name: "dynamicTypeSize", isFollowed: false) { AnyView($0.dynamicTypeSize(.xxxLarge)) },
        Value(name: "layoutDirection", isFollowed: false) {
            AnyView($0.environment(\.layoutDirection, .rightToLeft))
        },
        Value(name: "focusable false", isFollowed: false) { AnyView($0.focusable(false)) },
    ]

    private static let date = FieldHarness.date(2026, 12, 17)

    /// A picker under a value, with everything a Mac's settings could change pinned outside it.
    private static func pinned(_ picker: some View, under value: Value?) -> some View {
        (value?.apply(AnyView(picker)) ?? AnyView(picker))
            .environment(\.locale, Locale(identifier: "en_US")).environment(\.timeZone, .gmt)
            .environment(\.colorScheme, .light)
    }

    private static func report(of view: NSControl, in host: some View) -> Report {
        Report(
            fittingSize: view.fittingSize, fontSize: view.font?.pointSize, isEnabled: view.isEnabled,
            isDark: view.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua,
            acceptsFirstResponder: view.acceptsFirstResponder, hostSize: NSHostingView(rootView: host).fittingSize)
    }

    private static func native(under value: Value?) throws -> Report {
        let view = pinned(
            DatePicker("Date", selection: .constant(date), displayedComponents: [.date, .hourAndMinute]), under: value)
        return report(of: try Offscreen.view(of: NSDatePicker.self, hosting: view), in: view)
    }

    private static func ours(under value: Value?) throws -> Report {
        let view = pinned(
            MacDatePicker("Date", selection: .constant(date), displayedComponents: [.date, .hourAndMinute]),
            under: value)
        return report(of: try Offscreen.control(hosting: view), in: view)
    }

    @Test func withNoValueBothPickersReportTheSame() throws {
        #expect(try Self.ours(under: nil).settings == Self.native(under: nil).settings)
    }

    @Test(arguments: values)
    func underEachValueBothPickersReportTheSame(value: Value) throws {
        let native = try Self.native(under: value)

        let ours = try Self.ours(under: value)
        #expect(ours.settings == native.settings, "native: \(native)")
        // The value is one the native picker follows, or one it ignores, as the product page says.
        // An ignored value may still change the label beside the picker, so the size of the whole
        // view is left out there.
        let plain = (ours: try Self.ours(under: nil), native: try Self.native(under: nil))
        if value.isFollowed {
            #expect(native != plain.native && ours != plain.ours, "native: \(native), ours: \(ours)")
        } else {
            #expect(native.picker == plain.native.picker, "native: \(native)")
            #expect(ours.picker == plain.ours.picker, "ours: \(ours)")
        }
    }
}
