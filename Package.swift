// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PocketShelfCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(name: "PocketShelfCore", targets: ["PocketShelfCore"])
    ],
    targets: [
        .target(
            name: "PocketShelfCore",
            path: ".",
            exclude: [
                "App",
                "Views",
                "Web",
                "Tests",
                "PocketShelf",
                "PocketShelf.xcodeproj",
                "scripts",
                "README.md",
                "project.yml",
                "Bridge/AIConnectWebView.swift",
                "Bridge/ScriptMessageBridge.swift",
                "Bridge/LocalWebServer.swift"
            ],
            sources: [
                "Models/ShelfItem.swift",
                "Models/SampleShelf.swift",
                "Models/ShelfStore.swift",
                "Bridge/HandoffRouter.swift",
                "Bridge/BridgePayload.swift",
                "Bridge/BridgeDispatcher.swift",
                "Bridge/BridgeLogEntry.swift",
                "Bridge/MCPToolCatalog.swift",
                "Sources/PocketShelfCore/PocketShelfCore.swift"
            ]
        ),
        .testTarget(
            name: "PocketShelfCoreTests",
            dependencies: ["PocketShelfCore"],
            path: "Tests/PocketShelfCoreTests"
        )
    ]
)
