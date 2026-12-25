// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "itu-r-bs-1770",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "ITU R BS 1770", targets: ["ITU R BS 1770"]),
        .library(name: "ITU R BS 1770 Signal", targets: ["ITU R BS 1770 Signal"]),
    ],
    traits: [
        .trait(name: "Signal", description: "ITU R BS 1770 Signal: a Signal<Float> of swift-signal measured, balanced and brought to a loudness")
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/itu-r-bs", branch: "main"),
        .package(url: "https://github.com/rule-codes/iso-9899", branch: "main"),
        .package(url: "https://github.com/rule-codes/signal", branch: "main"),
        .package(url: "https://github.com/rule-codes/numeric", branch: "main"),
        .package(url: "https://github.com/rule-codes/rational", branch: "main"),
        .package(url: "https://github.com/rule-codes/product", branch: "main", traits: ["Macro"]),
    ],
    targets: [
        .target(
            name: "ITU R BS 1770",
            dependencies: [
                .product(name: "ITU R BS", package: "itu-r-bs"),
                .product(name: "ISO 9899", package: "iso-9899"),
                .product(name: "Product Macro", package: "product"),
            ]
        ),
        .target(
            name: "ITU R BS 1770 Signal",
            dependencies: [
                .target(name: "ITU R BS 1770"),
                .product(name: "Signal", package: "signal", condition: .when(traits: ["Signal"])),
                .product(name: "Numeric", package: "numeric", condition: .when(traits: ["Signal"])),
                .product(name: "Rational", package: "rational", condition: .when(traits: ["Signal"])),
            ]
        ),
        .testTarget(
            name: "ITU R BS 1770 Tests",
            dependencies: [
                .target(name: "ITU R BS 1770"),
                .product(name: "ISO 9899", package: "iso-9899"),
            ]
        ),
        .testTarget(
            name: "ITU R BS 1770 Signal Tests",
            dependencies: [
                .target(name: "ITU R BS 1770 Signal"),
                .product(name: "Signal", package: "signal", condition: .when(traits: ["Signal"])),
                .product(name: "Numeric", package: "numeric", condition: .when(traits: ["Signal"])),
                .product(name: "Rational", package: "rational", condition: .when(traits: ["Signal"])),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
