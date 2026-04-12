// swift-tools-version: 6.0
import PackageDescription
import CompilerPluginSupport

let package = Package(
    name: "SwiftAspectOrientedMacro",
    platforms: [
        .macOS(.v14),
        .iOS(.v17),
        .tvOS(.v17),
        .watchOS(.v10),
        .macCatalyst(.v17),
    ],
    products: [
        .library(
            name: "SwiftAOP",
            targets: ["SwiftAOP"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-syntax.git", from: "600.0.0"),
    ],
    targets: [
        // Shared library containing the macro expansion logic (importable by tests).
        .target(
            name: "SwiftAOPMacroCore",
            dependencies: [
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
                .product(name: "SwiftDiagnostics", package: "swift-syntax"),
            ]
        ),
        // Compiler plugin entry point — re-exports SwiftAOPMacroCore.
        .macro(
            name: "SwiftAOPMacros",
            dependencies: [
                "SwiftAOPMacroCore",
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax"),
            ]
        ),
        .target(
            name: "SwiftAOP",
            dependencies: ["SwiftAOPMacros"]
        ),
        .executableTarget(
            name: "SwiftAOPTests",
            dependencies: ["SwiftAOP"],
            path: "Sources/SwiftAOPTests"
        ),
        .executableTarget(
            name: "SwiftAOPMacrosTests",
            dependencies: [
                "SwiftAOPMacroCore",
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacroExpansion", package: "swift-syntax"),
                .product(name: "SwiftParser", package: "swift-syntax"),
            ],
            path: "Sources/SwiftAOPMacrosTests"
        ),
    ]
)
