// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "PanicAnalyzer",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "PanicAnalyzer", targets: ["PanicAnalyzer"])
    ],
    targets: [
        .executableTarget(
            name: "PanicAnalyzer",
            path: "PanicAnalyzer",
            exclude: [
                "Resources"
            ]
        )
    ]
)
