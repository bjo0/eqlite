// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "TrainToZone",
    platforms: [.macOS(.v13)],
    targets: [
        // Pure, deterministic simulation. No UI imports: this is the part a server would run.
        .target(name: "GameCore"),
        .executableTarget(name: "TrainToZone", dependencies: ["GameCore"]),
        // Headless balance/regression harness.
        .executableTarget(name: "simcheck", dependencies: ["GameCore"]),
    ]
)
