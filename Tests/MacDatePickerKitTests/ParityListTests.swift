import Foundation
import Testing

/// The parity lists of `docs/parity` hold well-formed entries, each member once. The lists are
/// read from Apple's documentation by `scripts/parity_lists.py`; this test needs no network. It
/// asks for no member: the macOS list is compared with the package by `ParitySupersetTests`, and
/// the iOS list is documentation only.
@Suite struct ParityListTests {
    struct List: Decodable {
        let source: String
        let roots: [String]
        let members: [Member]
    }

    struct Member: Decodable {
        let symbol: String
        let kind: String
        let declaration: String
        let url: String
        let availability: [String: Availability]
        let macOS: Bool
        let status: String
        /// Why a member has the status it has. A member that is not adopted names its reason.
        let reason: String?
    }

    struct Availability: Decodable {
        let introduced: String?
        let deprecated: String?
        let beta: Bool?
    }

    enum Platform: String, CaseIterable {
        case macOS = "macos"
        case iOS = "ios"

        /// The platform name Apple's documentation gives the list's own members.
        var documentationName: String {
            switch self {
            case .macOS: "macOS"
            case .iOS: "iOS"
            }
        }
    }

    /// The statuses that need no reason: a member the package offers, in the macOS list, and a
    /// member nobody decided about, in the iOS list, which is documentation only. Every other
    /// status names its reason. `ParitySupersetTests` compares the macOS list with the package.
    static let plainStatuses: Set<String> = ["offered", "pending"]
    static let statuses = plainStatuses.union(["exception", "missing", "not adopted"])
    static let documentation = "https://developer.apple.com/documentation/"

    static func list(_ platform: Platform) throws -> List {
        let file = URL(filePath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "docs/parity/\(platform.rawValue).json")
        return try JSONDecoder().decode(List.self, from: Data(contentsOf: file))
    }

    @Test(arguments: Platform.allCases)
    func everyEntryIsWellFormed(platform: Platform) throws {
        let list = try Self.list(platform)

        #expect(!list.members.isEmpty)
        #expect(list.roots.allSatisfy { $0.hasPrefix(Self.documentation) })
        for member in list.members {
            #expect(!member.symbol.isEmpty, "\(member.url)")
            #expect(!member.kind.isEmpty, "\(member.symbol)")
            #expect(!member.declaration.isEmpty, "\(member.symbol)")
            #expect(member.url.hasPrefix(Self.documentation), "\(member.symbol)")
            #expect(!member.availability.isEmpty, "\(member.symbol)")
            #expect(member.macOS == (member.availability["macOS"] != nil), "\(member.symbol)")
            #expect(Self.statuses.contains(member.status), "\(member.symbol): \(member.status)")
            #expect(
                Self.plainStatuses.contains(member.status) == (member.reason ?? "").isEmpty, "\(member.symbol)")
        }
    }

    @Test(arguments: Platform.allCases)
    func everyMemberIsListedOnce(platform: Platform) throws {
        let members = try Self.list(platform).members
        let urls = Dictionary(grouping: members, by: \.url).filter { $0.value.count > 1 }.keys
        // Overloads share a name, so a member is its name with its declaration.
        let symbols = Dictionary(grouping: members) { "\($0.symbol) \($0.declaration)" }
            .filter { $0.value.count > 1 }.keys

        #expect(urls.isEmpty, "\(urls.sorted())")
        #expect(symbols.isEmpty, "\(symbols.sorted())")
    }

    @Test func theMacOSListHoldsOnlyWhatMacOSHas() throws {
        let members = try Self.list(.macOS).members

        #expect(members.allSatisfy { $0.macOS })
    }

    @Test func theIOSListHoldsOnlyWhatIOSHas() throws {
        let members = try Self.list(.iOS).members

        #expect(members.allSatisfy { $0.availability[Platform.iOS.documentationName] != nil })
    }
}
