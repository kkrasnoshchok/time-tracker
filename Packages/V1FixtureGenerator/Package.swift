// swift-tools-version: 6.2
// Writes the v1 disk fixture. Run only through generate.sh, which builds it against TimeTrackerCore at tag
// v1-0.1.1 in a separate worktree (AD-18: v2 code never regenerates the fixture).
import PackageDescription

let package = Package(
    name: "V1FixtureGenerator",
    platforms: [.macOS(.v26)],
    dependencies: [.package(path: "../TimeTrackerCore")],
    targets: [
        .executableTarget(
            name: "V1FixtureGenerator",
            dependencies: [.product(name: "TimeTrackerCore", package: "TimeTrackerCore")]
        )
    ],
    swiftLanguageModes: [.v6]
)
