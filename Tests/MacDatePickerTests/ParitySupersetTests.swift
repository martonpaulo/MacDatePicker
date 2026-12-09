import AppKit
import SwiftUI
import Testing

@testable import MacDatePicker

/// MacDatePicker offers every member of the native macOS date picker that `docs/parity/macos.json`
/// lists, with the same name. It is a superset check: a member the package adds never fails it,
/// and nothing about iOS is part of it.
///
/// Each member the list calls `offered` has its evidence here, a reference the compiler checks, so
/// a member that is removed or renamed does not build. A member that is not offered is an
/// `exception` or `missing` in the list, with its reason; any other member fails the test.
@Suite struct ParitySupersetTests {
    private struct List: Decodable {
        let members: [Member]
    }

    private struct Member: Decodable {
        let symbol: String
        let declaration: String
        let status: String
        let reason: String?

        /// The member's name, with what tells its overloads apart.
        var key: String {
            ([symbol] + ParitySupersetTests.overloadMarks.filter(declaration.contains)).joined(separator: " ")
        }
    }

    /// The types that tell one overload of an initializer from another.
    private nonisolated static let overloadMarks = [resource, "LocalizedStringKey", text, closed, from, through]
    private nonisolated static let resource = "LocalizedStringResource"
    private nonisolated static let text = "StringProtocol"
    private nonisolated static let closed = "ClosedRange"
    private nonisolated static let from = "PartialRangeFrom"
    private nonisolated static let through = "PartialRangeThrough"

    private static func members() throws -> [Member] {
        let file = URL(filePath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "docs/parity/macos.json")
        return try JSONDecoder().decode(List.self, from: Data(contentsOf: file)).members
    }

    // MARK: Evidence

    private typealias Control = MacDatePickerControl

    /// The properties of `NSDatePicker`, and of its cell, by their native names.
    private static let properties: [String: PartialKeyPath<Control>] = [
        "backgroundColor": \.backgroundColor, "calendar": \.calendar, "datePickerElements": \.datePickerElements,
        "datePickerMode": \.datePickerMode, "datePickerStyle": \.datePickerStyle, "dateValue": \.dateValue,
        "delegate": \.delegate, "drawsBackground": \.drawsBackground, "isBezeled": \.isBezeled,
        "isBordered": \.isBordered, "locale": \.locale, "maxDate": \.maxDate, "minDate": \.minDate,
        "presentsCalendarOverlay": \.presentsCalendarOverlay, "textColor": \.textColor,
        "timeInterval": \.timeInterval, "timeZone": \.timeZone,
    ]

    /// The native types the package takes as they are, so each of their members exists: the
    /// property or the function here has that very type.
    private static let reusedTypes: [String: Any] = [
        "NSDatePicker.ElementFlags": \Control.datePickerElements as KeyPath<Control, NSDatePicker.ElementFlags>,
        "NSDatePicker.Mode": \Control.datePickerMode as KeyPath<Control, NSDatePicker.Mode>,
        "NSDatePicker.Style": \Control.datePickerStyle as KeyPath<Control, NSDatePicker.Style>,
        "DatePickerComponents": MacDatePickerHost.elements(for:)
            as @MainActor (DatePickerComponents) -> NSDatePicker.ElementFlags,
    ]

    /// The other members: a type under its `Mac` name, a style, or an initializer that is called.
    private static func others() -> [String: Any] {
        nonisolatedOthers().merging(
            [
                "NSDatePicker": Control.self,
                "NSDatePickerCellDelegate": (any MacDatePickerDelegate).self,
                "DatePicker.Components": MacDatePicker<Text>.Components.self,
                "DatePickerStyle": (any MacDatePickerStyle).self,
                "DatePickerStyle.Body": MacDefaultDatePickerStyle.Body.self,
                "DatePickerStyle.Configuration": MacDefaultDatePickerStyle.Configuration.self,
                // A closure, not the unapplied method: the method is main-actor isolated in a
                // nonisolated style, and its reference would send the style across.
                "DatePickerStyle.makeBody(configuration:)": {
                    @MainActor (style: MacDefaultDatePickerStyle, configuration: MacDatePickerStyleConfiguration) in
                    style.makeBody(configuration: configuration)
                },
                "DatePickerStyle.automatic": MacDefaultDatePickerStyle.automatic,
                "DatePickerStyle.compact": MacCompactDatePickerStyle.compact,
                "DatePickerStyle.field": MacFieldDatePickerStyle.field,
                "DatePickerStyle.graphical": MacGraphicalDatePickerStyle.graphical,
                "DatePickerStyle.stepperField": MacStepperFieldDatePickerStyle.stepperField,
                "DefaultDatePickerStyle": MacDefaultDatePickerStyle.self,
                "DefaultDatePickerStyle.init()": MacDefaultDatePickerStyle(),
            ]
        ) { first, _ in first }
    }

    /// The members the list records as `nonisolated`, as SwiftUI declares them. This function is
    /// nonisolated too, so a member that is main-actor isolated in the package does not build here
    /// ([#53](https://github.com/martonpaulo/MacDatePicker/issues/53)).
    private nonisolated static func nonisolatedOthers() -> [String: Any] {
        let date = Binding.constant(Date.now)
        let title = LocalizedStringResource("Start")
        let word = String("Start")
        let now = Date.now
        let plain = "DatePicker.init(_:selection:displayedComponents:)"
        let ranged = "DatePicker.init(_:selection:in:displayedComponents:)"
        let labelled = "DatePicker.init(selection:in:displayedComponents:label:)"
        let label = { Text(verbatim: word) }
        return [
            "DatePicker": MacDatePicker<Text>.self,
            "CompactDatePickerStyle": MacCompactDatePickerStyle.self,
            "CompactDatePickerStyle.init()": MacCompactDatePickerStyle(),
            "FieldDatePickerStyle": MacFieldDatePickerStyle.self,
            "FieldDatePickerStyle.init()": MacFieldDatePickerStyle(),
            "GraphicalDatePickerStyle": MacGraphicalDatePickerStyle.self,
            "GraphicalDatePickerStyle.init()": MacGraphicalDatePickerStyle(),
            "StepperFieldDatePickerStyle": MacStepperFieldDatePickerStyle.self,
            "StepperFieldDatePickerStyle.init()": MacStepperFieldDatePickerStyle(),
            "\(plain) \(resource)": MacDatePicker(title, selection: date, displayedComponents: .date),
            "\(plain) LocalizedStringKey": MacDatePicker("Start", selection: date, displayedComponents: .date),
            "\(plain) \(text)": MacDatePicker(word, selection: date, displayedComponents: .date),
            "\(ranged) \(resource) \(closed)": MacDatePicker(title, selection: date, in: now...now),
            "\(ranged) \(resource) \(from)": MacDatePicker(title, selection: date, in: now...),
            "\(ranged) \(resource) \(through)": MacDatePicker(title, selection: date, in: ...now),
            "\(ranged) LocalizedStringKey \(closed)": MacDatePicker("Start", selection: date, in: now...now),
            "\(ranged) LocalizedStringKey \(from)": MacDatePicker("Start", selection: date, in: now...),
            "\(ranged) LocalizedStringKey \(through)": MacDatePicker("Start", selection: date, in: ...now),
            "\(ranged) \(text) \(closed)": MacDatePicker(word, selection: date, in: now...now),
            "\(ranged) \(text) \(from)": MacDatePicker(word, selection: date, in: now...),
            "\(ranged) \(text) \(through)": MacDatePicker(word, selection: date, in: ...now),
            "DatePicker.init(selection:displayedComponents:label:)": MacDatePicker(
                selection: date, displayedComponents: .date, label: label),
            "\(labelled) \(closed)": MacDatePicker(selection: date, in: now...now, label: label),
            "\(labelled) \(from)": MacDatePicker(selection: date, in: now..., label: label),
            "\(labelled) \(through)": MacDatePicker(selection: date, in: ...now, label: label),
        ]
    }

    /// The evidence for a member, or `nil` when the package has none.
    private static func evidence(for member: Member, in others: [String: Any]) -> Any? {
        if let other = others[member.key] { return other }
        if let reused = reusedTypes.first(where: { member.symbol == $0.key || member.symbol.hasPrefix($0.key + ".") }) {
            return reused.value
        }
        for owner in ["NSDatePicker.", "NSDatePickerCell."] where member.symbol.hasPrefix(owner) {
            return properties[String(member.symbol.dropFirst(owner.count))]
        }
        return nil
    }

    // MARK: The runtime's list

    /// The properties the Objective-C runtime gives a class, by the name Swift reads: the getter's
    /// when it has one, so `bezeled` is `isBezeled`. A property that the superclass answers too,
    /// such as `hash` or `isBezeled` of a cell, is not the class's own, and a private one starts
    /// with `_`.
    private static func runtimeProperties(of type: AnyClass) -> Set<String> {
        var count: UInt32 = 0
        guard let list = class_copyPropertyList(type, &count) else { return [] }
        defer { free(list) }
        var names: Set<String> = []
        for property in UnsafeBufferPointer(start: list, count: Int(count)) {
            let name = String(cString: property_getName(property))
            var swiftName = name
            if let getter = property_copyAttributeValue(property, "G") {
                swiftName = String(cString: getter)
                free(getter)
            }
            if name.hasPrefix("_") { continue }
            if let superclass = class_getSuperclass(type),
                class_respondsToSelector(superclass, NSSelectorFromString(swiftName))
            {
                continue
            }
            names.insert(swiftName)
        }
        return names
    }

    /// The runtime's properties that the control lacks and that the list does not give a reason
    /// for, each as `Owner.name`.
    private static func unexplained(
        _ runtime: [(owner: String, names: Set<String>)], offered: Set<String>, explained: Set<String>
    ) -> [String] {
        runtime.flatMap { entry in
            entry.names.filter { !offered.contains($0) }.map { "\(entry.owner).\($0)" }
                .filter { !explained.contains($0) }
        }
        .sorted()
    }

    // MARK: Tests

    /// The committed list cannot fall behind the SDK the gate builds with: a property that the
    /// runtime gives `NSDatePicker` or `NSDatePickerCell` is offered, or the list names it as an
    /// exception or as missing ([#63](https://github.com/martonpaulo/MacDatePicker/issues/63)).
    @Test func everyRuntimePropertyOfTheNativeClassesIsOfferedOrHasItsReason() throws {
        let runtime: [(owner: String, names: Set<String>)] = [
            ("NSDatePicker", Self.runtimeProperties(of: NSDatePicker.self)),
            ("NSDatePickerCell", Self.runtimeProperties(of: NSDatePickerCell.self)),
        ]
        let explained = Set(try Self.members().filter { $0.status != "offered" }.map(\.symbol))

        #expect(runtime.allSatisfy { !$0.names.isEmpty })
        #expect(runtime.first?.names.isSuperset(of: ["dateValue", "isBezeled", "minDate"]) == true)
        let missing = Self.unexplained(runtime, offered: Set(Self.properties.keys), explained: explained)
        #expect(
            missing.isEmpty,
            "Native properties the control lacks: offer each, or list it as an exception or as missing, with the reason: \(missing)"
        )
    }

    @Test func aRuntimePropertyTheControlLacksIsFoundUnlessTheListExplainsIt() {
        let runtime: [(owner: String, names: Set<String>)] = [("NSDatePicker", ["dateValue", "pastelColor"])]

        #expect(Self.unexplained(runtime, offered: ["dateValue"], explained: []) == ["NSDatePicker.pastelColor"])
        #expect(Self.unexplained(runtime, offered: ["dateValue"], explained: ["NSDatePicker.pastelColor"]).isEmpty)
    }

    @Test func everyNativeMemberIsOfferedOrHasItsReason() throws {
        let others = Self.others()
        let members = try Self.members()

        #expect(Set(members.map(\.key)).count == members.count)
        for member in members {
            let evidence = Self.evidence(for: member, in: others)
            switch member.status {
            case "offered":
                #expect(evidence != nil, "\(member.key) is listed as offered and the package has no such member")
            case "exception", "missing":
                #expect(evidence == nil, "\(member.key) exists: list it as offered")
                #expect(!(member.reason ?? "").isEmpty, "\(member.key) is not offered and gives no reason")
            default:
                Issue.record(
                    "\(member.key) is a native member with the status \(member.status): offer it, or list it as an exception or as missing, with the reason"
                )
            }
        }
    }

    /// A member that SwiftUI declares `nonisolated` has its evidence in `nonisolatedOthers()`,
    /// where the compiler checks that the package's member is nonisolated too.
    @Test func everyNonisolatedNativeMemberIsNonisolatedHere() throws {
        let evidence = Self.nonisolatedOthers()
        let nonisolatedMembers = try Self.members().filter {
            $0.status == "offered" && $0.declaration.contains("nonisolated ")
        }

        #expect(!nonisolatedMembers.isEmpty)
        for member in nonisolatedMembers {
            #expect(
                evidence[member.key] != nil,
                "\(member.key) is nonisolated natively: give its evidence in nonisolatedOthers()")
        }
    }

    @Test func everyPieceOfEvidenceNamesAListedMember() throws {
        let members = try Self.members()
        let keys = Set(members.map(\.key))
        let symbols = Set(members.map(\.symbol))

        #expect(Self.others().keys.filter { !keys.contains($0) }.isEmpty)
        #expect(Self.reusedTypes.keys.allSatisfy(symbols.contains))
        #expect(Self.properties.keys.allSatisfy { symbols.contains("NSDatePicker.\($0)") })
    }

    /// The behaviour side of a name: a new control has the values a new `NSDatePicker` has.
    @Test func aNewControlHasTheNativeDefaults() {
        let native = NSDatePicker()
        let control = Control(frame: .zero)

        #expect(control.datePickerStyle == native.datePickerStyle)
        #expect(control.datePickerMode == native.datePickerMode)
        #expect(control.datePickerElements == native.datePickerElements)
        #expect(control.isBezeled == native.isBezeled)
        #expect(control.isBordered == native.isBordered)
        #expect(control.drawsBackground == native.drawsBackground)
        #expect(control.presentsCalendarOverlay == native.presentsCalendarOverlay)
        #expect(control.timeInterval == native.timeInterval)
        #expect(control.minDate == native.minDate && control.maxDate == native.maxDate)
        #expect(control.calendar == native.calendar && control.locale == native.locale)
        #expect(control.timeZone == native.timeZone)
        #expect(control.textColor == native.textColor)
    }
}
