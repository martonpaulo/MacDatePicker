// swift-tools-version: 6.4
import PackageDescription

// The released manifest: the library and its tests. It does not turn warnings into errors, so an
// app that vendors the package keeps building when a newer SDK adds a warning; the project's own
// gate does (`make build`, `make test`). The demo app and the measurement tools are the nested
// package `Tools` (#48).
let swiftSettings: [SwiftSetting] = [
    .swiftLanguageMode(.v6)
]

// The two library targets optimize a release build for size, not speed: an app that links the
// package gains about 63 KB less, and no measured operation gets slower beyond the run-to-run
// spread (#122). SwiftPM accepts `unsafeFlags` in a dependency pinned by version from tools
// version 6.2. A debug build keeps `-Onone`.
let librarySettings = swiftSettings + [.unsafeFlags(["-Osize"], .when(configuration: .release))]

// The date rules import only Foundation, so they build and test on every platform SwiftPM runs on,
// Linux included. They keep the nonisolated default, so their callers decide isolation.
var products: [Product] = []
var targets: [Target] = [
    .target(
        name: "MacDatePickerKit",
        swiftSettings: librarySettings,
        // Only the control uses the rules, inside the same app, so the app's exports list leaves
        // their symbols out (#122). The flag is Apple's linker's.
        linkerSettings: [
            .unsafeFlags(
                ["-Xlinker", "-unexported_symbol", "-Xlinker", "_$s16MacDatePickerKit*"], .when(platforms: [.macOS]))
        ]
    ),
    .testTarget(
        name: "MacDatePickerKitTests",
        dependencies: ["MacDatePickerKit"],
        swiftSettings: swiftSettings
    ),
]

// The control needs AppKit and SwiftUI, so its product and targets exist on a Mac, and also when
// the Swift Package Index reads the manifest (`SPI_PROCESSING` set), which it does on Linux: its
// page then lists the library product (#29). Any other Linux build sees the rules alone.
#if os(macOS)
    let declaresControl = true
#else
    let declaresControl = Context.environment["SPI_PROCESSING"] != nil
#endif

if declaresControl {
    products.append(.library(name: "MacDatePicker", targets: ["MacDatePicker"]))
    targets += [
        .target(
            name: "MacDatePicker",
            dependencies: ["MacDatePickerKit"],
            swiftSettings: librarySettings + [.defaultIsolation(MainActor.self)]
        ),
        .testTarget(
            name: "MacDatePickerTests",
            dependencies: ["MacDatePicker"],
            swiftSettings: swiftSettings + [.defaultIsolation(MainActor.self)]
        ),
    ]
}

let package = Package(
    name: "MacDatePicker",
    platforms: [
        .macOS(.v27)
    ],
    products: products,
    targets: targets
)
