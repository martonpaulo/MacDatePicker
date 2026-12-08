// swift-tools-version: 6.4
import PackageDescription

// The demo app and the measurement tools. They live in a package of their own, which depends on
// the library by path, so the released manifest declares the library alone and an app that adds
// MacDatePicker never sees or builds them (#48). This manifest is the project's own, so it keeps
// every warning an error.
let swiftSettings: [SwiftSetting] = [
    .swiftLanguageMode(.v6),
    .treatAllWarnings(as: .error),
    .defaultIsolation(MainActor.self),
]

let package = Package(
    name: "MacDatePickerTools",
    platforms: [
        .macOS(.v27)
    ],
    dependencies: [
        .package(name: "MacDatePicker", path: "..")
    ],
    targets: [
        // The demo app of the screen check: each capability beside the native control.
        .executableTarget(
            name: "MacDatePickerDemo",
            dependencies: [.product(name: "MacDatePicker", package: "MacDatePicker")],
            swiftSettings: swiftSettings
        ),
        // The measurement tools of `make measure`. The tool reads both controls by their public
        // API; the two sample apps differ only in the date picker they show, and their sizes give
        // the growth an app pays for MacDatePicker, which `make size` holds under its limit.
        .executableTarget(
            name: "MacDatePickerMeasure",
            dependencies: [.product(name: "MacDatePicker", package: "MacDatePicker")],
            swiftSettings: swiftSettings
        ),
        .executableTarget(
            name: "MeasureSampleNative",
            swiftSettings: swiftSettings
        ),
        .executableTarget(
            name: "MeasureSampleMacDatePicker",
            dependencies: [.product(name: "MacDatePicker", package: "MacDatePicker")],
            swiftSettings: swiftSettings
        ),
    ]
)
