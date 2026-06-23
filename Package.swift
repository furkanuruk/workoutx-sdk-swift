// swift-tools-version:5.7
import PackageDescription

let package = Package(
    name: "WorkoutX",
    platforms: [
        .iOS(.v13),
        .macOS(.v10_15),
        .watchOS(.v6),
        .tvOS(.v13),
    ],
    products: [
        .library(name: "WorkoutX", targets: ["WorkoutX"]),
    ],
    targets: [
        .target(name: "WorkoutX", path: "Sources/WorkoutX"),
        .testTarget(name: "WorkoutXTests", dependencies: ["WorkoutX"], path: "Tests/WorkoutXTests"),
    ]
)
