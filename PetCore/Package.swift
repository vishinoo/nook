// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "PetCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "PetCore", targets: ["PetCore"]),
    ],
    targets: [
        .target(name: "PetCore", resources: [.process("Resources")]),
        // Renders app + widget screens to PNG on a Mac, so we can check the look without a phone.
        .executableTarget(name: "Snapshots", dependencies: ["PetCore"]),
        .testTarget(name: "PetCoreTests", dependencies: ["PetCore"]),
    ]
)
