import Foundation
import SwiftSyntax
import SwiftParser
import SwiftSyntaxMacros
import SwiftSyntaxMacroExpansion

/// Lightweight macro expansion test helper (no XCTest dependency).

nonisolated(unsafe) var testCount = 0
nonisolated(unsafe) var failures: [String] = []

private func expandSource(
    _ source: String,
    macros: [String: any Macro.Type]
) -> (String, BasicMacroExpansionContext) {
    let sourceFile = Parser.parse(source: source)
    let context = BasicMacroExpansionContext(
        sharingWith: BasicMacroExpansionContext(),
        lexicalContext: []
    )
    let expanded = sourceFile.expand(
        macros: macros,
        contextGenerator: { _ in context },
        indentationWidth: .spaces(4)
    )
    return (expanded.description, context)
}

func expectExpansionContains(
    source: String,
    macros: [String: any Macro.Type],
    contains expected: [String],
    file: String = #file,
    line: Int = #line,
    testName: String
) {
    testCount += 1
    let (expandedSource, _) = expandSource(source, macros: macros)

    var passed = true
    for exp in expected {
        if !expandedSource.contains(exp) {
            let msg = "FAIL [\(testName)] expected expansion to contain: \"\(exp)\"\n  Expanded:\n\(expandedSource)"
            failures.append(msg)
            print("  \(msg)")
            passed = false
        }
    }
    if passed {
        print("  ok: \(testName)")
    }
}

func expectExpansionNotContains(
    source: String,
    macros: [String: any Macro.Type],
    notContains unexpected: [String],
    file: String = #file,
    line: Int = #line,
    testName: String
) {
    testCount += 1
    let (expandedSource, _) = expandSource(source, macros: macros)

    var passed = true
    for unexp in unexpected {
        if expandedSource.contains(unexp) {
            let msg = "FAIL [\(testName)] expansion should NOT contain: \"\(unexp)\"\n  Expanded:\n\(expandedSource)"
            failures.append(msg)
            print("  \(msg)")
            passed = false
        }
    }
    if passed {
        print("  ok: \(testName)")
    }
}

func expectDiagnostic(
    source: String,
    macros: [String: any Macro.Type],
    containsMessage expected: String,
    file: String = #file,
    line: Int = #line,
    testName: String
) {
    testCount += 1
    let (_, context) = expandSource(source, macros: macros)

    let messages = context.diagnostics.map { "\($0)" }
    if messages.contains(where: { $0.contains(expected) }) {
        print("  ok: \(testName)")
    } else {
        let msg = "FAIL [\(testName)] expected diagnostic containing: \"\(expected)\"\n  Got: \(messages)"
        failures.append(msg)
        print("  \(msg)")
    }
}

func printSummary() {
    print("\nRan \(testCount) unit tests", terminator: "\n")
    if failures.isEmpty {
        print("All unit tests passed.")
    } else {
        print("\(failures.count) failure(s):")
        for f in failures { print("  \(f)") }
        Foundation.exit(1)
    }
}
