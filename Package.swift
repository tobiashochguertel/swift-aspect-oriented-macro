// swift-tools-version: 6.0
import CompilerPluginSupport
import PackageDescription

let package = Package(
    name: "swift-aspect-oriented-macro",
    platforms: [
        .macOS(.v14),
        .iOS(.v17),
        .tvOS(.v17),
        .watchOS(.v10),
        .macCatalyst(.v17),
    ],
    products: [
        .library(
            name: "swift-aspect-oriented-macro",
            targets: ["SwiftAspectOrientedMacro"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-syntax.git", exact: "604.0.0"),
        .package(url: "https://github.com/swiftlang/swift-format.git", exact: "604.0.0"),
    ],
    targets: [
        .macro(
            name: "SwiftAOPMacros",
            dependencies: [
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax"),
                .product(name: "SwiftDiagnostics", package: "swift-syntax"),
            ]
        ),
        .target(
            name: "SwiftAspectOrientedMacro",
            dependencies: ["SwiftAOPMacros"]
        ),
        .executableTarget(
            name: "SwiftAOPExamples",
            dependencies: ["SwiftAspectOrientedMacro"],
            path: "Examples"
        ),
        .testTarget(
            name: "SwiftAOPTests",
            dependencies: ["SwiftAspectOrientedMacro"]
        ),
        .testTarget(
            name: "SwiftAOPMacrosTests",
            dependencies: [
                "SwiftAOPMacros",
                .product(name: "SwiftSyntaxMacrosTestSupport", package: "swift-syntax"),
            ]
        ),
    ]
)
