// swift-tools-version: 6.4
// The measurement tools of `make measure`, kept out of the library's own manifest so the package
// itself still has no dependency. They run on a Mac only and read the control by its public API,
// as an app does. scripts/measure.sh builds and runs them; docs/architecture.md › Measurements.
import PackageDescription

let swiftSettings: [SwiftSetting] = [
    .swiftLanguageMode(.v6),
    .treatAllWarnings(as: .error),
    .defaultIsolation(MainActor.self),
]

let package = Package(
    name: "MacDatePickerMeasure",
    platforms: [.macOS(.v27)],
    dependencies: [.package(name: "MacDatePicker", path: "../..")],
    targets: [
        // Speed, extensions, hit targets and accessibility elements, as JSON on standard output.
        .executableTarget(
            name: "Measure",
            dependencies: [.product(name: "MacDatePicker", package: "MacDatePicker")],
            swiftSettings: swiftSettings
        ),
        // Two sample apps that differ only in the date picker they show; their sizes give the
        // growth an app pays for MacDatePicker.
        .executableTarget(name: "SampleNative", swiftSettings: swiftSettings),
        .executableTarget(
            name: "SampleMacDatePicker",
            dependencies: [.product(name: "MacDatePicker", package: "MacDatePicker")],
            swiftSettings: swiftSettings
        ),
    ]
)
