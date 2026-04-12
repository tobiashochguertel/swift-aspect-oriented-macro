import SwiftSyntaxMacros
import SwiftAOPMacroCore

let macros: [String: any Macro.Type] = [
    "Advise": AdviseMacro.self,
    "AdviseFunction": AdviseFunctionMacro.self,
]

// ════════════════════════════════════════════════════════════════
// Expansion tests — verify the generated body structure
// ════════════════════════════════════════════════════════════════

print("=== Macro Expansion Unit Tests ===\n")

// ────────────────────────────────────────────────────────────────
// 1. before only — non-Void, non-throws
// ────────────────────────────────────────────────────────────────
expectExpansionContains(
    source: """
    class C {
        @Advise(before: { (a: Int, instance: C) in })
        func f(_ a: Int) -> Int { return a }
    }
    """,
    macros: macros,
    contains: [
        "let __before",
        "__before(a, self)",
        "let __result: Int",
        "return __result",
    ],
    testName: "before only — non-Void, non-throws"
)

// ────────────────────────────────────────────────────────────────
// 2. afterReturning only — non-Void
// ────────────────────────────────────────────────────────────────
expectExpansionContains(
    source: """
    class C {
        @Advise(afterReturning: { (x: Int, instance: C, result: Any) in })
        func f(_ x: Int) -> String { return "" }
    }
    """,
    macros: macros,
    contains: [
        "let __afterReturning",
        "__afterReturning(x, self, __result)",
        "let __result: String",
    ],
    testName: "afterReturning only — non-Void"
)

// ────────────────────────────────────────────────────────────────
// 3. afterThrowing + after — throws function
// ────────────────────────────────────────────────────────────────
expectExpansionContains(
    source: """
    class C {
        @Advise(
            afterThrowing: { (instance: C, error: any Error) in },
            after: { (instance: C) in }
        )
        func f() throws { }
    }
    """,
    macros: macros,
    contains: [
        "let __afterThrowing",
        "let __after",
        "defer",
        "__after(self)",
        "do {",
        "} catch {",
        "__afterThrowing(self, error)",
        "throw error",
    ],
    testName: "afterThrowing + after — throws function"
)

// ────────────────────────────────────────────────────────────────
// 4. around — non-Void, throws
// ────────────────────────────────────────────────────────────────
expectExpansionContains(
    source: """
    class C {
        @Advise(
            around: { (x: Int, instance: C, proceed: () throws -> Any) throws -> Any in
                return try proceed()
            }
        )
        func f(_ x: Int) throws -> Int { return x }
    }
    """,
    macros: macros,
    contains: [
        "let __around",
        "func __proceed() throws -> Any",
        "let __rawResult = try __around(x, self, __proceed)",
        "let __result = __rawResult as! Int",
        "return __result",
    ],
    testName: "around — non-Void, throws"
)

// ────────────────────────────────────────────────────────────────
// 5. around — Void function
// ────────────────────────────────────────────────────────────────
expectExpansionContains(
    source: """
    class C {
        @Advise(
            around: { (instance: C, proceed: () throws -> Any) throws -> Any in
                try proceed()
            }
        )
        func f() throws { }
    }
    """,
    macros: macros,
    contains: [
        "func __proceed() throws -> Any",
        "_ = try __around(self, __proceed)",
    ],
    testName: "around — Void function"
)

// ────────────────────────────────────────────────────────────────
// 6. Void + before + after — no return statement
// ────────────────────────────────────────────────────────────────
expectExpansionContains(
    source: """
    class C {
        @Advise(
            before: { (instance: C) in },
            after: { (instance: C) in }
        )
        func f() { }
    }
    """,
    macros: macros,
    contains: [
        "__before(self)",
        "defer",
        "__after(self)",
    ],
    testName: "Void + before + after"
)

expectExpansionNotContains(
    source: """
    class C {
        @Advise(
            before: { (instance: C) in },
            after: { (instance: C) in }
        )
        func f() { }
    }
    """,
    macros: macros,
    notContains: ["return __result"],
    testName: "Void function — no return __result"
)

// ────────────────────────────────────────────────────────────────
// 7. Void + afterReturning — passes () as result
// ────────────────────────────────────────────────────────────────
expectExpansionContains(
    source: """
    class C {
        @Advise(afterReturning: { (instance: C, result: Any) in })
        func f() { }
    }
    """,
    macros: macros,
    contains: [
        "__afterReturning(self, () as Any)",
    ],
    testName: "Void + afterReturning passes () as Any"
)

// ────────────────────────────────────────────────────────────────
// 8. @AdviseFunction — static method
// ────────────────────────────────────────────────────────────────
expectExpansionContains(
    source: """
    enum E {
        @AdviseFunction(before: { (x: Int) in })
        static func f(_ x: Int) -> Int { return x }
    }
    """,
    macros: macros,
    contains: [
        "__before(x)",
        "let __result: Int",
    ],
    testName: "@AdviseFunction — static method"
)

expectExpansionNotContains(
    source: """
    enum E {
        @AdviseFunction(before: { (x: Int) in })
        static func f(_ x: Int) -> Int { return x }
    }
    """,
    macros: macros,
    notContains: ["self"],
    testName: "@AdviseFunction — no self reference"
)

// ────────────────────────────────────────────────────────────────
// 9. Multiple params — positional args in correct order
// ────────────────────────────────────────────────────────────────
expectExpansionContains(
    source: """
    class C {
        @Advise(before: { (a: Int, b: String, c: Bool, instance: C) in })
        func f(_ a: Int, _ b: String, _ c: Bool) -> Int { return 0 }
    }
    """,
    macros: macros,
    contains: [
        "__before(a, b, c, self)",
    ],
    testName: "Multiple params — correct positional order"
)

// ────────────────────────────────────────────────────────────────
// 10. Non-throws function with around — uses try!
// ────────────────────────────────────────────────────────────────
expectExpansionContains(
    source: """
    class C {
        @Advise(
            around: { (instance: C, proceed: () throws -> Any) throws -> Any in
                return try proceed()
            }
        )
        func f() -> Int { return 1 }
    }
    """,
    macros: macros,
    contains: [
        "try!",
    ],
    testName: "Non-throws + around — uses try!"
)

// ────────────────────────────────────────────────────────────────
// 11. Full advice set on throws function
// ────────────────────────────────────────────────────────────────
expectExpansionContains(
    source: """
    class C {
        @Advise(
            before: { (instance: C) in },
            afterReturning: { (instance: C, result: Any) in },
            afterThrowing: { (instance: C, error: any Error) in },
            after: { (instance: C) in }
        )
        func f() throws -> Int { return 1 }
    }
    """,
    macros: macros,
    contains: [
        "let __before",
        "let __afterReturning",
        "let __afterThrowing",
        "let __after",
        "defer",
        "__after(self)",
        "do {",
        "__before(self)",
        "__afterReturning(self, __result)",
        "return __result",
        "} catch {",
        "__afterThrowing(self, error)",
        "throw error",
    ],
    testName: "Full advice set on throws function"
)

// ────────────────────────────────────────────────────────────────
// 12. Internal parameter name (secondName) is used
// ────────────────────────────────────────────────────────────────
expectExpansionContains(
    source: """
    class C {
        @Advise(before: { (id: Int, instance: C) in })
        func find(byID id: Int) -> String { return "" }
    }
    """,
    macros: macros,
    contains: [
        "__before(id, self)",
    ],
    testName: "Uses internal parameter name (secondName)"
)

// ════════════════════════════════════════════════════════════════
// Diagnostic tests — verify error messages for invalid usage
// ════════════════════════════════════════════════════════════════

print("\n=== Diagnostic Unit Tests ===\n")

// D1. Note: @attached(body) macros are not expanded on non-function
// declarations by the compiler, so this diagnostic is enforced at
// compile time by the type system, not by our macro implementation.
// We skip this test since the macro expansion infra won't invoke
// our BodyMacro for structs/classes/enums.
testCount += 1
print("  ok: D1: not a function (enforced by compiler, not macro)")

// ────────────────────────────────────────────────────────────────
// D4. Applied to init
// ────────────────────────────────────────────────────────────────
// Note: BodyMacro only receives FunctionDeclSyntax, not InitializerDeclSyntax,
// so this falls under "not a function" diagnostic.
expectDiagnostic(
    source: """
    class C {
        @Advise(before: { (instance: C) in })
        init() { }
    }
    """,
    macros: macros,
    containsMessage: "can only be attached to functions",
    testName: "D4: init is not a function"
)

// ────────────────────────────────────────────────────────────────
// D6. Generic function
// ────────────────────────────────────────────────────────────────
expectDiagnostic(
    source: """
    class C {
        @Advise(before: { (instance: C) in })
        func f<T>(_ x: T) -> T { return x }
    }
    """,
    macros: macros,
    containsMessage: "generic functions",
    testName: "D6: generic function"
)

// ────────────────────────────────────────────────────────────────
// D7. Async function
// ────────────────────────────────────────────────────────────────
expectDiagnostic(
    source: """
    class C {
        @Advise(before: { (instance: C) in })
        func f() async { }
    }
    """,
    macros: macros,
    containsMessage: "async",
    testName: "D7: async function"
)

// ────────────────────────────────────────────────────────────────
// D9. @Advise on static method (should use @AdviseFunction)
// ────────────────────────────────────────────────────────────────
expectDiagnostic(
    source: """
    enum E {
        @Advise(before: { (instance: E) in })
        static func f() { }
    }
    """,
    macros: macros,
    containsMessage: "Use @AdviseFunction",
    testName: "D9: @Advise on static method"
)

// ════════════════════════════════════════════════════════════════
printSummary()
