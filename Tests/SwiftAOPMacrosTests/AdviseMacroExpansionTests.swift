import SwiftAOPMacros
import SwiftSyntaxMacros
import SwiftSyntaxMacrosTestSupport
import Testing

nonisolated(unsafe) private let testMacros: [String: any Macro.Type] = [
    "Advise": AdviseMacro.self,
    "AdviseFunction": AdviseFunctionMacro.self,
]

@Suite("Macro expansion")
struct AdviseMacroExpansionTests {

    @Test("before only — non-Void, non-throws")
    func beforeOnlyNonVoidNonThrows() {
        assertMacroExpansion(
            """
            class C {
                @Advise(before: { (instance: C, a: Int) in })
                func f(_ a: Int) -> Int { return a }
            }
            """,
            expandedSource: """
                class C {
                    func f(_ a: Int) -> Int {
                        let __before = { (instance: C, a: Int) in
                        }
                        __before(self, a)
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

    @Test("afterReturning only — non-Void")
    func afterReturningOnlyNonVoid() {
        assertMacroExpansion(
            """
            class C {
                @Advise(afterReturning: { (instance: C, x: Int, result: Any) in })
                func f(_ x: Int) -> String { return "" }
            }
            """,
            expandedSource: """
                class C {
                    func f(_ x: Int) -> String {
                        let __afterReturning = { (instance: C, x: Int, result: Any) in
                        }
                        let __result: String = {
                            return ""
                        }()
                        __afterReturning(self, x, __result as Any)
                        return __result
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("afterThrowing + after — throws function")
    func afterThrowingAndAfterOnThrowsFunction() {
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
                            try ({
                            })()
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

    @Test("around — non-Void, throws")
    func aroundNonVoidThrows() {
        assertMacroExpansion(
            """
            class C {
                @Advise(
                    around: { (instance: C, x: Int, proceed: () throws -> Any) throws -> Any in
                        return try proceed()
                    }
                )
                func f(_ x: Int) throws -> Int { return x }
            }
            """,
            expandedSource: """
                class C {
                    func f(_ x: Int) throws -> Int {
                        let __around = { (instance: C, x: Int, proceed: () throws -> Any) throws -> Any in
                            return try proceed()
                        }
                        func __proceed() throws -> Any {

                            return x
                        }
                        let __rawResult = try __around(self, x, __proceed)
                        let __result = __rawResult as! Int
                        return __result
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("around — Void function")
    func aroundVoidFunction() {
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

    @Test("Void + before + after")
    func voidWithBeforeAndAfter() {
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
                        ({

                        })()
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("Void + afterReturning passes () as Any")
    func voidAfterReturningPassesUnitAsAny() {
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
                        ({

                        })()
                        __afterReturning(self, () as Any)
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("@AdviseFunction — static method")
    func adviseFunctionStaticMethod() {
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

    @Test("Multiple params — correct positional order")
    func multipleParamsCorrectOrder() {
        assertMacroExpansion(
            """
            class C {
                @Advise(before: { (instance: C, a: Int, b: String, c: Bool) in })
                func f(_ a: Int, _ b: String, _ c: Bool) -> Int { return 0 }
            }
            """,
            expandedSource: """
                class C {
                    func f(_ a: Int, _ b: String, _ c: Bool) -> Int {
                        let __before = { (instance: C, a: Int, b: String, c: Bool) in
                        }
                        __before(self, a, b, c)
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

    @Test("Non-throws + around — uses try!")
    func nonThrowsAroundUsesTryBang() {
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

    @Test("Uses internal parameter name (secondName)")
    func usesInternalParameterName() {
        assertMacroExpansion(
            """
            class C {
                @Advise(before: { (instance: C, id: Int) in })
                func find(byID id: Int) -> String { return "" }
            }
            """,
            expandedSource: """
                class C {
                    func find(byID id: Int) -> String {
                        let __before = { (instance: C, id: Int) in
                        }
                        __before(self, id)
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

@Suite("Diagnostics")
struct AdviseMacroDiagnosticTests {

    @Test("init is not a function")
    func initIsNotAFunction() {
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
                DiagnosticSpec(
                    message: "@Advise can only be attached to functions", line: 2, column: 5)
            ],
            macros: testMacros
        )
    }

    @Test("generic function")
    func genericFunction() {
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
                DiagnosticSpec(
                    message: "@Advise does not support generic functions in v1", line: 2, column: 5)
            ],
            macros: testMacros
        )
    }

    @Test("async function")
    func asyncFunction() {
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
                DiagnosticSpec(
                    message: "@Advise does not support async functions in v1", line: 2, column: 5)
            ],
            macros: testMacros
        )
    }

    @Test("@Advise on static method")
    func adviseOnStaticMethod() {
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
                    message:
                        "@Advise cannot be attached to static/class methods or free functions. Use @AdviseFunction instead",
                    line: 2, column: 5
                )
            ],
            macros: testMacros
        )
    }
}
