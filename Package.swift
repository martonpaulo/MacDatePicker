// swift-tools-version: 6.4
import PackageDescription

let swiftSettings: [SwiftSetting] = [
    .swiftLanguageMode(.v6),
    .treatAllWarnings(as: .error),
]

// The date rules import only Foundation, so they build and test on every platform SwiftPM runs on,
// Linux included. They keep the nonisolated default, so their callers decide isolation.
var products: [Product] = []
var targets: [Target] = [
    .target(
        name: "MacDatePickerKit",
        swiftSettings: swiftSettings
    ),
    .testTarget(
        name: "MacDatePickerKitTests",
        dependencies: ["MacDatePickerKit"],
        swiftSettings: swiftSettings
    ),
]

// The control needs AppKit and SwiftUI, so its targets exist only when the package is resolved on
// a Mac. A Linux build sees the rules alone.
#if os(macOS)
    products.append(.library(name: "MacDatePicker", targets: ["MacDatePicker"]))
    targets += [
        .target(
            name: "MacDatePicker",
            dependencies: ["MacDatePickerKit"],
            swiftSettings: swiftSettings + [.defaultIsolation(MainActor.self)]
        ),
        // The demo app of the screen check. It is no product: a package that depends on this one
        // never builds it, and `make size` does not count it.
        .executableTarget(
            name: "MacDatePickerDemo",
            dependencies: ["MacDatePicker"],
            swiftSettings: swiftSettings + [.defaultIsolation(MainActor.self)]
        ),
        // The measurement tools of `make measure`, as the demo app no product. The tool reads
        // both controls by their public API; the two sample apps differ only in the date picker
        // they show, and their sizes give the growth an app pays for MacDatePicker.
        .executableTarget(
            name: "MacDatePickerMeasure",
            dependencies: ["MacDatePicker"],
            swiftSettings: swiftSettings + [.defaultIsolation(MainActor.self)]
        ),
        .executableTarget(
            name: "MeasureSampleNative",
            swiftSettings: swiftSettings + [.defaultIsolation(MainActor.self)]
        ),
        .executableTarget(
            name: "MeasureSampleMacDatePicker",
            dependencies: ["MacDatePicker"],
            swiftSettings: swiftSettings + [.defaultIsolation(MainActor.self)]
        ),
        .testTarget(
            name: "MacDatePickerTests",
            dependencies: ["MacDatePicker"],
            swiftSettings: swiftSettings + [.defaultIsolation(MainActor.self)]
        ),
    ]
#endif

let package = Package(
    name: "MacDatePicker",
    platforms: [
        .macOS(.v27)
    ],
    products: products,
    targets: targets
)
