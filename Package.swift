// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Counted",
    platforms: [.macOS(.v13)],
    // GameCore as a library, so the Godot bridge (godot/bridge, its own package) can build on it.
    products: [.library(name: "GameCore", targets: ["GameCore"])],
    targets: [
        // Pure, deterministic simulation. No UI imports: this is the part a server would run.
        .target(name: "GameCore"),
        .executableTarget(name: "Counted", dependencies: ["GameCore"]),
        // Headless balance/regression harness.
        .executableTarget(name: "simcheck", dependencies: ["GameCore"]),
    ]
)
