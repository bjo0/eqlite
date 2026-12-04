// swift-tools-version:5.9
import PackageDescription

// To-do 79: the rules (GameCore, in the package two folders up) built as a library that the Godot
// engine loads, on macOS, Windows and Linux. A package of its own so that the Mac game and
// simcheck never have to build SwiftGodot. Built and tried by scripts/godot-check.sh.
let package = Package(
    name: "CountedBridge",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "CountedBridge", type: .dynamic, targets: ["CountedBridge"]),
    ],
    dependencies: [
        // Pinned to one commit (3 December 2026, for Godot 4.7) so that a build is the same every time.
        .package(url: "https://github.com/migueldeicaza/SwiftGodot", revision: "0e1abfc672d8134cc410973d9c74d450540b1a94"),
        .package(name: "Counted", path: "../.."),
    ],
    targets: [
        .target(
            name: "CountedBridge",
            dependencies: [
                // The static build of SwiftGodot, so the bridge is one file with nothing beside it.
                .product(name: "SwiftGodotStatic", package: "SwiftGodot"),
                .product(name: "GameCore", package: "Counted"),
            ]
        ),
    ]
)
