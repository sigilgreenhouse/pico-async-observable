// swift-tools-version: 6.0
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "AsyncObservable",
    platforms: [
        .macOS(.v14),
        .iOS(.v17),
        .tvOS(.v17),
        .watchOS(.v10),
        .visionOS(.v2),
    ],
    products: [
        .library(
            name: "AsyncObservable",
            targets: ["AsyncObservableCore", "AsyncObservable"]
        ),
        .library(
            name: "AsyncObservableCore",
            targets: ["AsyncObservableCore"]
        ),
    ],
    targets: [
        .target(
            name: "AsyncObservableCore"
        ),
        .target(
            name: "AsyncObservable",
            dependencies: [
                "AsyncObservableCore"
            ]
        ),
    ]
)
