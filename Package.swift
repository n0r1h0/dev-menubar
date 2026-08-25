// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "DevMenuBar",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "DevMenuBar",
            path: "Sources/DevMenuBar"
        )
    ]
)
