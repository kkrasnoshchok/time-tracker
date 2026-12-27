// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "TimeTrackerCore",
    platforms: [.macOS(.v26)],
    products: [
        .library(name: "TimeTrackerCore", targets: ["TimeTrackerCore"])
    ],
    targets: [
        .target(name: "TimeTrackerCore"),
        .executableTarget(name: "TimeTrackerInstaller", dependencies: ["TimeTrackerCore"]),
        .testTarget(
            name: "TimeTrackerCoreTests",
            dependencies: ["TimeTrackerCore"],
            resources: [.copy("Fixtures")]
        )
    ],
    swiftLanguageModes: [.v6]
)
