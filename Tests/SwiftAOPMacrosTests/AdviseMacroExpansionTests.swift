import XCTest
import SwiftSyntaxMacros
import SwiftSyntaxMacrosTestSupport
import SwiftAOPMacroCore

private let testMacros: [String: any Macro.Type] = [
    "Advise": AdviseMacro.self,
    "AdviseFunction": AdviseFunctionMacro.self,
]

final class AdviseMacroExpansionTests: XCTestCase {

    // MARK: - before

    func testBeforeOnlyNonVoidNonThrows() {
        assertMacroExpansion(
            """
            class C {
                @Advise(before: { (a: Int, instance: C) in })
                func f(_ a: Int) -> Int { return a }
            }
            """,
            expandedSource: """
            class C {
                func f(_ a: Int) -> Int {
                    let __before = { (a: Int, instance: C) in
                    }
                    __before(a, self)
                    let __result: Int = {
                        return a
                    }()
                    return __result
                }
            }
            """,
            macros: testMacros
        )
    }

    // MARK: - afterReturning

    func testAfterReturningOnlyNonVoid() {
        assertMacroExpansion(
            """
            class C {
                @Advise(afterReturning: { (x: Int, instance: C, result: Any) in })
                func f(_ x: Int) -> String { return "" }
            }
            """,
            expandedSource: """
            class C {
                func f(_ x: Int) -> String {
                    let __afterReturning = { (x: Int, instance: C, result: Any) in
                    }
                    let __result: String = {
                        return ""
                    }()
                    __afterReturning(x, self, __result)
                    return __result
                }
            }
            """,
            macros: testMacros
        )
    }

    // MARK: - afterThrowing + after

    func testAfterThrowingAndAfterOnThrowsFunction() {
        assertMacroExpansion(
            """
            class C {
                @Advise(
                    afterThrowing: { (instance: C, error: any Error) in },
                    after: { (instance: C) in }
                )
                func f() throws { }
            }
            """,
            expandedSource: """
            class C {
                func f() throws {
                    let __afterThrowing = { (instance: C, error: any Error) in
                    }
                    let __after = { (instance: C) in
                    }
                    defer {
                        __after(self)
                    }
                    do {
                        do {

                        }
                    } catch {
                        __afterThrowing(self, error)
                        throw error
                    }
                }
            }
            """,
            macros: testMacros
        )
    }

    // MARK: - around

    func testAroundNonVoidThrows() {
        assertMacroExpansion(
            """
            class C {
                @Advise(
                    around: { (x: Int, instance: C, proceed: () throws -> Any) throws -> Any in
                        return try proceed()
                    }
                )
                func f(_ x: Int) throws -> Int { return x }
            }
            """,
            expandedSource: """
            class C {
                func f(_ x: Int) throws -> Int {
                    let __around = { (x: Int, instance: C, proceed: () throws -> Any) throws -> Any in
                        return try proceed()
                    }
                    func __proceed() throws -> Any {

                        return x
                    }
                    let __rawResult = try __around(x, self, __proceed)
                    let __result = __rawResult as! Int
                    return __result
                }
            }
            """,
            macros: testMacros
        )
    }

    func testAroundVoidFunction() {
        assertMacroExpansion(
            """
            class C {
                @Advise(
                    around: { (instance: C, proceed: () throws -> Any) throws -> Any in
                        try proceed()
                    }
                )
                func f() throws { }
            }
            """,
            expandedSource: """
            class C {
                func f() throws {
                    let __around = { (instance: C, proceed: () throws -> Any) throws -> Any in
                        try proceed()
                    }
                    func __proceed() throws -> Any {

                    }
                    _ = try __around(self, __proceed)
                }
            }
            """,
            macros: testMacros
        )
    }

    // MARK: - Void

    func testVoidWithBeforeAndAfter() {
        assertMacroExpansion(
            """
            class C {
                @Advise(
                    before: { (instance: C) in },
                    after: { (instance: C) in }
                )
                func f() { }
            }
            """,
            expandedSource: """
            class C {
                func f() {
                    let __before = { (instance: C) in
                    }
                    let __after = { (instance: C) in
                    }
                    defer {
                        __after(self)
                    }
                    __before(self)
                    do {

                    }
                }
            }
            """,
            macros: testMacros
        )
    }

    func testVoidAfterReturningPassesUnitAsAny() {
        assertMacroExpansion(
            """
            class C {
                @Advise(afterReturning: { (instance: C, result: Any) in })
                func f() { }
            }
            """,
            expandedSource: """
            class C {
                func f() {
                    let __afterReturning = { (instance: C, result: Any) in
                    }
                    do {

                    }
                    __afterReturning(self, () as Any)
                }
            }
            """,
            macros: testMacros
        )
    }

    // MARK: - @AdviseFunction

    func testAdviseFunctionStaticMethod() {
        assertMacroExpansion(
            """
            enum E {
                @AdviseFunction(before: { (x: Int) in })
                static func f(_ x: Int) -> Int { return x }
            }
            """,
            expandedSource: """
            enum E {
                static func f(_ x: Int) -> Int {
                    let __before = { (x: Int) in
                    }
                    __before(x)
                    let __result: Int = {
                        return x
                    }()
                    return __result
                }
            }
            """,
            macros: testMacros
        )
    }

    // MARK: - Multiple params

    func testMultipleParamsCorrectOrder() {
        assertMacroExpansion(
            """
            class C {
                @Advise(before: { (a: Int, b: String, c: Bool, instance: C) in })
                func f(_ a: Int, _ b: String, _ c: Bool) -> Int { return 0 }
            }
            """,
            expandedSource: """
            class C {
                func f(_ a: Int, _ b: String, _ c: Bool) -> Int {
                    let __before = { (a: Int, b: String, c: Bool, instance: C) in
                    }
                    __before(a, b, c, self)
                    let __result: Int = {
                        return 0
                    }()
                    return __result
                }
            }
            """,
            macros: testMacros
        )
    }

    // MARK: - Non-throws + around uses try!

    func testNonThrowsAroundUsesTryBang() {
        assertMacroExpansion(
            """
            class C {
                @Advise(
                    around: { (instance: C, proceed: () throws -> Any) throws -> Any in
                        return try proceed()
                    }
                )
                func f() -> Int { return 1 }
            }
            """,
            expandedSource: """
            class C {
                func f() -> Int {
                    let __around = { (instance: C, proceed: () throws -> Any) throws -> Any in
                        return try proceed()
                    }
                    func __proceed() throws -> Any {

                        return 1
                    }
                    let __rawResult = try! __around(self, __proceed)
                    let __result = __rawResult as! Int
                    return __result
                }
            }
            """,
            macros: testMacros
        )
    }

    // MARK: - Internal parameter name (secondName)

    func testUsesInternalParameterName() {
        assertMacroExpansion(
            """
            class C {
                @Advise(before: { (id: Int, instance: C) in })
                func find(byID id: Int) -> String { return "" }
            }
            """,
            expandedSource: """
            class C {
                func find(byID id: Int) -> String {
                    let __before = { (id: Int, instance: C) in
                    }
                    __before(id, self)
                    let __result: String = {
                        return ""
                    }()
                    return __result
                }
            }
            """,
            macros: testMacros
        )
    }
}

// MARK: - Diagnostic tests

final class AdviseMacroDiagnosticTests: XCTestCase {

    func testInitIsNotAFunction() {
        assertMacroExpansion(
            """
            class C {
                @Advise(before: { (instance: C) in })
                init() { }
            }
            """,
            expandedSource: """
            class C {
                init() { }
            }
            """,
            diagnostics: [
                DiagnosticSpec(message: "@Advise can only be attached to functions", line: 2, column: 5),
            ],
            macros: testMacros
        )
    }

    func testGenericFunction() {
        assertMacroExpansion(
            """
            class C {
                @Advise(before: { (instance: C) in })
                func f<T>(_ x: T) -> T { return x }
            }
            """,
            expandedSource: """
            class C {
                func f<T>(_ x: T) -> T { return x }
            }
            """,
            diagnostics: [
                DiagnosticSpec(message: "@Advise does not support generic functions in v1", line: 2, column: 5),
            ],
            macros: testMacros
        )
    }

    func testAsyncFunction() {
        assertMacroExpansion(
            """
            class C {
                @Advise(before: { (instance: C) in })
                func f() async { }
            }
            """,
            expandedSource: """
            class C {
                func f() async { }
            }
            """,
            diagnostics: [
                DiagnosticSpec(message: "@Advise does not support async functions in v1", line: 2, column: 5),
            ],
            macros: testMacros
        )
    }

    func testAdviseOnStaticMethod() {
        assertMacroExpansion(
            """
            enum E {
                @Advise(before: { (instance: E) in })
                static func f() { }
            }
            """,
            expandedSource: """
            enum E {
                static func f() { }
            }
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "@Advise cannot be attached to static/class methods or free functions. Use @AdviseFunction instead",
                    line: 2, column: 5
                ),
            ],
            macros: testMacros
        )
    }
}
