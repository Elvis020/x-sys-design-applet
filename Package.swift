// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "XLearningLoopMac",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "XLearningLoopMac", targets: ["XLearningLoopMac"])
    ],
    targets: [
        .executableTarget(
            name: "XLearningLoopMac",
            path: "Sources"
        )
    ]
)
