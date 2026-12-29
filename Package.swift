// swift-tools-version: 6.0
import PackageDescription
let package = Package(
    name: "Trajecta", platforms: [.macOS(.v14)],
    products: [.executable(name: "Trajecta", targets: ["Trajecta"]), .library(name: "TrajectaCore", targets: ["TrajectaCore"])],
    targets: [.target(name: "TrajectaCore"), .executableTarget(name: "Trajecta", dependencies: ["TrajectaCore"]), .testTarget(name: "TrajectaCoreTests", dependencies: ["TrajectaCore"])],
    swiftLanguageModes: [.v6]
)
