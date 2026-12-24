// swift-tools-version: 6.0
// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import PackageDescription

let package = Package(
    name: "Platea",
    platforms: [.iOS(.v16), .tvOS(.v16), .macCatalyst(.v16), .visionOS(.v1), .macOS(.v13)],
    products: [
        .library(name: "Platea", targets: ["Platea"]),
        .library(name: "PlateaPaging", targets: ["PlateaPaging"]),
        .library(name: "PlateaSwiftUI", targets: ["PlateaSwiftUI"]),
    ],
    targets: [
        .target(name: "Platea"),
        .target(name: "PlateaPaging"),
        .target(name: "PlateaSwiftUI", dependencies: ["Platea"]),
        .target(name: "BeansModel", dependencies: ["PlateaPaging"], path: "Examples/Marketplace/Model"),
        .executableTarget(name: "GridExample", dependencies: ["Platea", "PlateaPaging"], path: "Examples/CLI"),
        .testTarget(name: "PlateaTests", dependencies: ["Platea"], exclude: ["UIKit"]),
        .testTarget(name: "PlateaPagingTests", dependencies: ["PlateaPaging"]),
        .testTarget(
            name: "BeansModelTests", dependencies: ["BeansModel", "PlateaPaging"],
            path: "Examples/Marketplace/ModelTests"),
    ],
    swiftLanguageModes: [.v6]
)
