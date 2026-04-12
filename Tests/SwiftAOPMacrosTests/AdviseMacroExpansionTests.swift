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

    @Test("after only — non-Void")
    func afterOnlyNonVoid() {
        assertMacroExpansion(
            """
            class C {
                @Advise(after: { (instance: C) in })
                func f() -> Int { return 1 }
            }
            """,
            expandedSource: """
                class C {
                    func f() -> Int {
                        let __after = { (instance: C) in
                        }
                        defer {
                            __after(self)
                        }
                        let __result: Int = {
                            return 1
                        }()
                        return __result
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("afterThrowing only — throws function")
    func afterThrowingOnlyOnThrowsFunction() {
        assertMacroExpansion(
            """
            class C {
                @Advise(afterThrowing: { (instance: C, error: any Error) in })
                func f() throws -> Int { return 1 }
            }
            """,
            expandedSource: """
                class C {
                    func f() throws -> Int {
                        let __afterThrowing = { (instance: C, error: any Error) in
                        }
                        do {
                            let __result: Int = try {
                                return 1
                            }()
                            return __result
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

    // MARK: - @AdviseFunction expansion tests

    @Test("@AdviseFunction — afterReturning non-Void")
    func adviseFunctionAfterReturning() {
        assertMacroExpansion(
            """
            enum E {
                @AdviseFunction(afterReturning: { (x: Int, result: Any) in })
                static func f(_ x: Int) -> String { return "" }
            }
            """,
            expandedSource: """
                enum E {
                    static func f(_ x: Int) -> String {
                        let __afterReturning = { (x: Int, result: Any) in
                        }
                        let __result: String = {
                            return ""
                        }()
                        __afterReturning(x, __result as Any)
                        return __result
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("@AdviseFunction — afterThrowing + after on throws")
    func adviseFunctionAfterThrowingAndAfter() {
        assertMacroExpansion(
            """
            enum E {
                @AdviseFunction(
                    afterThrowing: { (error: any Error) in },
                    after: { () in }
                )
                static func f() throws { }
            }
            """,
            expandedSource: """
                enum E {
                    static func f() throws {
                        let __afterThrowing = { (error: any Error) in
                        }
                        let __after = { () in
                        }
                        defer {
                            __after()
                        }
                        do {
                            try ({
                            })()
                        } catch {
                            __afterThrowing(error)
                            throw error
                        }
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("@AdviseFunction — after only")
    func adviseFunctionAfterOnly() {
        assertMacroExpansion(
            """
            enum E {
                @AdviseFunction(after: { () in })
                static func f() { }
            }
            """,
            expandedSource: """
                enum E {
                    static func f() {
                        let __after = { () in
                        }
                        defer {
                            __after()
                        }
                        ({
                        })()
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("@AdviseFunction — around non-Void throws")
    func adviseFunctionAroundNonVoidThrows() {
        assertMacroExpansion(
            """
            enum E {
                @AdviseFunction(
                    around: { (x: Int, proceed: () throws -> Any) throws -> Any in
                        return try proceed()
                    }
                )
                static func f(_ x: Int) throws -> Int { return x }
            }
            """,
            expandedSource: """
                enum E {
                    static func f(_ x: Int) throws -> Int {
                        let __around = { (x: Int, proceed: () throws -> Any) throws -> Any in
                            return try proceed()
                        }
                        func __proceed() throws -> Any {
                            return x
                        }
                        let __rawResult = try __around(x, __proceed)
                        let __result = __rawResult as! Int
                        return __result
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("@AdviseFunction — around Void")
    func adviseFunctionAroundVoid() {
        assertMacroExpansion(
            """
            enum E {
                @AdviseFunction(
                    around: { (proceed: () throws -> Any) throws -> Any in
                        try proceed()
                    }
                )
                static func f() throws { }
            }
            """,
            expandedSource: """
                enum E {
                    static func f() throws {
                        let __around = { (proceed: () throws -> Any) throws -> Any in
                            try proceed()
                        }
                        func __proceed() throws -> Any {
                        }
                        _ = try __around(__proceed)
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("@AdviseFunction — multiple params correct order")
    func adviseFunctionMultipleParams() {
        assertMacroExpansion(
            """
            enum E {
                @AdviseFunction(before: { (a: Int, b: String) in })
                static func f(_ a: Int, _ b: String) -> Int { return 0 }
            }
            """,
            expandedSource: """
                enum E {
                    static func f(_ a: Int, _ b: String) -> Int {
                        let __before = { (a: Int, b: String) in
                        }
                        __before(a, b)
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

    @Test("@AdviseFunction — non-throws around uses try!")
    func adviseFunctionNonThrowsAround() {
        assertMacroExpansion(
            """
            enum E {
                @AdviseFunction(
                    around: { (proceed: () throws -> Any) throws -> Any in
                        return try proceed()
                    }
                )
                static func f() -> Int { return 1 }
            }
            """,
            expandedSource: """
                enum E {
                    static func f() -> Int {
                        let __around = { (proceed: () throws -> Any) throws -> Any in
                            return try proceed()
                        }
                        func __proceed() throws -> Any {
                            return 1
                        }
                        let __rawResult = try! __around(__proceed)
                        let __result = __rawResult as! Int
                        return __result
                    }
                }
                """,
            macros: testMacros
        )
    }

    // MARK: - Advice combination tests

    @Test("before + afterReturning — non-Void")
    func beforeAndAfterReturningNonVoid() {
        assertMacroExpansion(
            """
            class C {
                @Advise(
                    before: { (instance: C, x: Int) in },
                    afterReturning: { (instance: C, x: Int, result: Any) in }
                )
                func f(_ x: Int) -> Int { return x }
            }
            """,
            expandedSource: """
                class C {
                    func f(_ x: Int) -> Int {
                        let __before = { (instance: C, x: Int) in
                        }
                        let __afterReturning = { (instance: C, x: Int, result: Any) in
                        }
                        __before(self, x)
                        let __result: Int = {
                            return x
                        }()
                        __afterReturning(self, x, __result as Any)
                        return __result
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("before + around — non-Void throws")
    func beforeAndAround() {
        assertMacroExpansion(
            """
            class C {
                @Advise(
                    before: { (instance: C) in },
                    around: { (instance: C, proceed: () throws -> Any) throws -> Any in
                        return try proceed()
                    }
                )
                func f() throws -> Int { return 1 }
            }
            """,
            expandedSource: """
                class C {
                    func f() throws -> Int {
                        let __before = { (instance: C) in
                        }
                        let __around = { (instance: C, proceed: () throws -> Any) throws -> Any in
                            return try proceed()
                        }
                        __before(self)
                        func __proceed() throws -> Any {
                            return 1
                        }
                        let __rawResult = try __around(self, __proceed)
                        let __result = __rawResult as! Int
                        return __result
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("around + afterReturning — non-Void throws")
    func aroundAndAfterReturning() {
        assertMacroExpansion(
            """
            class C {
                @Advise(
                    afterReturning: { (instance: C, result: Any) in },
                    around: { (instance: C, proceed: () throws -> Any) throws -> Any in
                        return try proceed()
                    }
                )
                func f() throws -> Int { return 1 }
            }
            """,
            expandedSource: """
                class C {
                    func f() throws -> Int {
                        let __afterReturning = { (instance: C, result: Any) in
                        }
                        let __around = { (instance: C, proceed: () throws -> Any) throws -> Any in
                            return try proceed()
                        }
                        func __proceed() throws -> Any {
                            return 1
                        }
                        let __rawResult = try __around(self, __proceed)
                        let __result = __rawResult as! Int
                        __afterReturning(self, __result as Any)
                        return __result
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("around + after — non-Void throws")
    func aroundAndAfter() {
        assertMacroExpansion(
            """
            class C {
                @Advise(
                    after: { (instance: C) in },
                    around: { (instance: C, proceed: () throws -> Any) throws -> Any in
                        return try proceed()
                    }
                )
                func f() throws -> Int { return 1 }
            }
            """,
            expandedSource: """
                class C {
                    func f() throws -> Int {
                        let __after = { (instance: C) in
                        }
                        let __around = { (instance: C, proceed: () throws -> Any) throws -> Any in
                            return try proceed()
                        }
                        defer {
                            __after(self)
                        }
                        func __proceed() throws -> Any {
                            return 1
                        }
                        let __rawResult = try __around(self, __proceed)
                        let __result = __rawResult as! Int
                        return __result
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("around + afterThrowing — non-Void throws")
    func aroundAndAfterThrowing() {
        assertMacroExpansion(
            """
            class C {
                @Advise(
                    afterThrowing: { (instance: C, error: any Error) in },
                    around: { (instance: C, proceed: () throws -> Any) throws -> Any in
                        return try proceed()
                    }
                )
                func f() throws -> Int { return 1 }
            }
            """,
            expandedSource: """
                class C {
                    func f() throws -> Int {
                        let __afterThrowing = { (instance: C, error: any Error) in
                        }
                        let __around = { (instance: C, proceed: () throws -> Any) throws -> Any in
                            return try proceed()
                        }
                        do {
                            func __proceed() throws -> Any {
                                return 1
                            }
                            let __rawResult = try __around(self, __proceed)
                            let __result = __rawResult as! Int
                            return __result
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

    @Test("before + afterThrowing + after — non-Void throws")
    func beforeAfterThrowingAfterNonVoidThrows() {
        assertMacroExpansion(
            """
            class C {
                @Advise(
                    before: { (instance: C, x: Int) in },
                    afterThrowing: { (instance: C, x: Int, error: any Error) in },
                    after: { (instance: C, x: Int) in }
                )
                func f(_ x: Int) throws -> Int { return x }
            }
            """,
            expandedSource: """
                class C {
                    func f(_ x: Int) throws -> Int {
                        let __before = { (instance: C, x: Int) in
                        }
                        let __afterThrowing = { (instance: C, x: Int, error: any Error) in
                        }
                        let __after = { (instance: C, x: Int) in
                        }
                        defer {
                            __after(self, x)
                        }
                        do {
                            __before(self, x)
                            let __result: Int = try {
                                return x
                            }()
                            return __result
                        } catch {
                            __afterThrowing(self, x, error)
                            throw error
                        }
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("afterThrowing on non-throws function — no do-catch")
    func afterThrowingOnNonThrows() {
        assertMacroExpansion(
            """
            class C {
                @Advise(afterThrowing: { (instance: C, error: any Error) in })
                func f() -> Int { return 1 }
            }
            """,
            expandedSource: """
                class C {
                    func f() -> Int {
                        let __result: Int = {
                            return 1
                        }()
                        return __result
                    }
                }
                """,
            macros: testMacros
        )
    }

    // MARK: - Return type variation tests

    @Test("Optional return type")
    func optionalReturnType() {
        assertMacroExpansion(
            """
            class C {
                @Advise(before: { (instance: C) in })
                func f() -> Int? { return nil }
            }
            """,
            expandedSource: """
                class C {
                    func f() -> Int? {
                        let __before = { (instance: C) in
                        }
                        __before(self)
                        let __result: Int? = {
                            return nil
                        }()
                        return __result
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("Tuple return type")
    func tupleReturnType() {
        assertMacroExpansion(
            """
            class C {
                @Advise(before: { (instance: C) in })
                func f() -> (Int, String) { return (1, "") }
            }
            """,
            expandedSource: """
                class C {
                    func f() -> (Int, String) {
                        let __before = { (instance: C) in
                        }
                        __before(self)
                        let __result: (Int, String) = {
                            return (1, "")
                        }()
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

@Suite("Async macro expansion")
struct AsyncAdviseMacroExpansionTests {

    @Test("async before only — non-Void, non-throws")
    func asyncBeforeOnlyNonVoidNonThrows() {
        assertMacroExpansion(
            """
            class C {
                @Advise(before: { (instance: C, a: Int) in })
                func f(_ a: Int) async -> Int { return a }
            }
            """,
            expandedSource: """
                class C {
                    func f(_ a: Int) async -> Int {
                        let __before = { (instance: C, a: Int) in
                        }
                        __before(self, a)
                        func __body() async -> Int {
                            return a
                        }
                        let __result: Int = await __body()
                        return __result
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("async afterThrowing + after — async throws function")
    func asyncAfterThrowingAndAfterOnThrowsFunction() {
        assertMacroExpansion(
            """
            class C {
                @Advise(
                    afterThrowing: { (instance: C, error: any Error) in },
                    after: { (instance: C) in }
                )
                func f() async throws { }
            }
            """,
            expandedSource: """
                class C {
                    func f() async throws {
                        let __afterThrowing = { (instance: C, error: any Error) in
                        }
                        let __after = { (instance: C) in
                        }
                        defer {
                            __after(self)
                        }
                        do {
                            func __body() async throws {
                            }
                            try await __body()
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

    @Test("async around — non-Void, throws")
    func asyncAroundNonVoidThrows() {
        assertMacroExpansion(
            """
            class C {
                @Advise(
                    around: { (instance: C, x: Int, proceed: () async throws -> Any) async throws -> Any in
                        return try await proceed()
                    }
                )
                func f(_ x: Int) async throws -> Int { return x }
            }
            """,
            expandedSource: """
                class C {
                    func f(_ x: Int) async throws -> Int {
                        let __around = { (instance: C, x: Int, proceed: () async throws -> Any) async throws -> Any in
                            return try await proceed()
                        }
                        func __proceed() async throws -> Any {

                            return x
                        }
                        let __rawResult = try await __around(self, x, __proceed)
                        let __result = __rawResult as! Int
                        return __result
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("async around — Void function")
    func asyncAroundVoidFunction() {
        assertMacroExpansion(
            """
            class C {
                @Advise(
                    around: { (instance: C, proceed: () async throws -> Any) async throws -> Any in
                        try await proceed()
                    }
                )
                func f() async throws { }
            }
            """,
            expandedSource: """
                class C {
                    func f() async throws {
                        let __around = { (instance: C, proceed: () async throws -> Any) async throws -> Any in
                            try await proceed()
                        }
                        func __proceed() async throws -> Any {

                        }
                        _ = try await __around(self, __proceed)
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("async non-throws + around — uses try! await")
    func asyncNonThrowsAroundUsesTryBang() {
        assertMacroExpansion(
            """
            class C {
                @Advise(
                    around: { (instance: C, proceed: () async throws -> Any) async throws -> Any in
                        return try await proceed()
                    }
                )
                func f() async -> Int { return 1 }
            }
            """,
            expandedSource: """
                class C {
                    func f() async -> Int {
                        let __around = { (instance: C, proceed: () async throws -> Any) async throws -> Any in
                            return try await proceed()
                        }
                        func __proceed() async throws -> Any {

                            return 1
                        }
                        let __rawResult = try! await __around(self, __proceed)

                        let __result = __rawResult as! Int
                        return __result
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("async Void + before + after")
    func asyncVoidWithBeforeAndAfter() {
        assertMacroExpansion(
            """
            class C {
                @Advise(
                    before: { (instance: C) in },
                    after: { (instance: C) in }
                )
                func f() async { }
            }
            """,
            expandedSource: """
                class C {
                    func f() async {
                        let __before = { (instance: C) in
                        }
                        let __after = { (instance: C) in
                        }
                        defer {
                            __after(self)
                        }
                        __before(self)
                        func __body() async {

                        }
                        await __body()
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("@AdviseFunction async — static method")
    func adviseFunctionAsyncStaticMethod() {
        assertMacroExpansion(
            """
            enum E {
                @AdviseFunction(before: { (x: Int) in })
                static func f(_ x: Int) async -> Int { return x }
            }
            """,
            expandedSource: """
                enum E {
                    static func f(_ x: Int) async -> Int {
                        let __before = { (x: Int) in
                        }
                        __before(x)
                        func __body() async -> Int {
                            return x
                        }
                        let __result: Int = await __body()
                        return __result
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("async afterReturning only — non-Void")
    func asyncAfterReturningOnlyNonVoid() {
        assertMacroExpansion(
            """
            class C {
                @Advise(afterReturning: { (instance: C, x: Int, result: Any) in })
                func f(_ x: Int) async -> String { return "" }
            }
            """,
            expandedSource: """
                class C {
                    func f(_ x: Int) async -> String {
                        let __afterReturning = { (instance: C, x: Int, result: Any) in
                        }
                        func __body() async -> String {
                            return ""
                        }
                        let __result: String = await __body()
                        __afterReturning(self, x, __result as Any)
                        return __result
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("@AdviseFunction async around — non-Void throws")
    func adviseFunctionAsyncAroundNonVoidThrows() {
        assertMacroExpansion(
            """
            enum E {
                @AdviseFunction(
                    around: { (x: Int, proceed: () async throws -> Any) async throws -> Any in
                        return try await proceed()
                    }
                )
                static func f(_ x: Int) async throws -> Int { return x }
            }
            """,
            expandedSource: """
                enum E {
                    static func f(_ x: Int) async throws -> Int {
                        let __around = { (x: Int, proceed: () async throws -> Any) async throws -> Any in
                            return try await proceed()
                        }
                        func __proceed() async throws -> Any {
                            return x
                        }
                        let __rawResult = try await __around(x, __proceed)
                        let __result = __rawResult as! Int
                        return __result
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("@AdviseFunction async afterThrowing + after — async throws")
    func adviseFunctionAsyncAfterThrowingAndAfter() {
        assertMacroExpansion(
            """
            enum E {
                @AdviseFunction(
                    afterThrowing: { (error: any Error) in },
                    after: { () in }
                )
                static func f() async throws { }
            }
            """,
            expandedSource: """
                enum E {
                    static func f() async throws {
                        let __afterThrowing = { (error: any Error) in
                        }
                        let __after = { () in
                        }
                        defer {
                            __after()
                        }
                        do {
                            func __body() async throws {
                            }
                            try await __body()
                        } catch {
                            __afterThrowing(error)
                            throw error
                        }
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

    @Test("@Advise on class method")
    func adviseOnClassMethod() {
        assertMacroExpansion(
            """
            class C {
                @Advise(before: { (instance: C) in })
                class func f() { }
            }
            """,
            expandedSource: """
                class C {
                    class func f() { }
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

    @Test("function without body")
    func missingBody() {
        assertMacroExpansion(
            """
            class C {
                @Advise(before: { (instance: C) in })
                func f()
            }
            """,
            expandedSource: """
                class C {
                    func f()
                }
                """,
            diagnostics: [
                DiagnosticSpec(
                    message: "@Advise requires a function body", line: 2, column: 5)
            ],
            macros: testMacros
        )
    }

    @Test("inout parameter")
    func inoutParameter() {
        assertMacroExpansion(
            """
            class C {
                @Advise(before: { (instance: C, x: Int) in })
                func f(_ x: inout Int) { x += 1 }
            }
            """,
            expandedSource: """
                class C {
                    func f(_ x: inout Int) { x += 1 }
                }
                """,
            diagnostics: [
                DiagnosticSpec(
                    message: "@Advise does not support inout or variadic parameters",
                    line: 2, column: 5)
            ],
            macros: testMacros
        )
    }

    @Test("variadic parameter")
    func variadicParameter() {
        assertMacroExpansion(
            """
            class C {
                @Advise(before: { (instance: C) in })
                func f(_ values: Int...) { }
            }
            """,
            expandedSource: """
                class C {
                    func f(_ values: Int...) { }
                }
                """,
            diagnostics: [
                DiagnosticSpec(
                    message: "@Advise does not support inout or variadic parameters",
                    line: 2, column: 5)
            ],
            macros: testMacros
        )
    }
}

@Suite("Generic macro expansion")
struct GenericMacroExpansionTests {

    @Test("generic before only — single type parameter")
    func genericBeforeOnlySingleTypeParam() {
        assertMacroExpansion(
            """
            class C {
                @Advise(before: { (instance: C, x: Any) in })
                func f<T>(_ x: T) -> T { return x }
            }
            """,
            expandedSource: """
                class C {
                    func f<T>(_ x: T) -> T {
                        let __before = { (instance: C, x: Any) in
                        }
                        __before(self, x)
                        let __result: T = {
                            return x
                        }()
                        return __result
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("generic multiple type parameters")
    func genericMultipleTypeParams() {
        assertMacroExpansion(
            """
            class C {
                @Advise(before: { (instance: C, x: Any, y: Any) in })
                func f<T, U>(_ x: T, _ y: U) -> T { return x }
            }
            """,
            expandedSource: """
                class C {
                    func f<T, U>(_ x: T, _ y: U) -> T {
                        let __before = { (instance: C, x: Any, y: Any) in
                        }
                        __before(self, x, y)
                        let __result: T = {
                            return x
                        }()
                        return __result
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("generic with where clause")
    func genericWithWhereClause() {
        assertMacroExpansion(
            """
            class C {
                @Advise(before: { (instance: C, x: Any) in })
                func f<T>(_ x: T) -> T where T: Equatable { return x }
            }
            """,
            expandedSource: """
                class C {
                    func f<T>(_ x: T) -> T where T: Equatable {
                        let __before = { (instance: C, x: Any) in
                        }
                        __before(self, x)
                        let __result: T = {
                            return x
                        }()
                        return __result
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("generic with compound return type")
    func genericCompoundReturnType() {
        assertMacroExpansion(
            """
            class C {
                @Advise(before: { (instance: C, x: Any) in })
                func f<T>(_ x: T) -> [T] { return [x] }
            }
            """,
            expandedSource: """
                class C {
                    func f<T>(_ x: T) -> [T] {
                        let __before = { (instance: C, x: Any) in
                        }
                        __before(self, x)
                        let __result: [T] = {
                            return [x]
                        }()
                        return __result
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("generic Void — before only")
    func genericVoidBeforeOnly() {
        assertMacroExpansion(
            """
            class C {
                @Advise(before: { (instance: C, x: Any) in })
                func f<T>(_ x: T) { }
            }
            """,
            expandedSource: """
                class C {
                    func f<T>(_ x: T) {
                        let __before = { (instance: C, x: Any) in
                        }
                        __before(self, x)
                        ({

                        })()
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("generic around — non-Void")
    func genericAroundNonVoid() {
        assertMacroExpansion(
            """
            class C {
                @Advise(
                    around: { (instance: C, x: Any, proceed: () throws -> Any) throws -> Any in
                        return try proceed()
                    }
                )
                func f<T>(_ x: T) throws -> T { return x }
            }
            """,
            expandedSource: """
                class C {
                    func f<T>(_ x: T) throws -> T {
                        let __around = { (instance: C, x: Any, proceed: () throws -> Any) throws -> Any in
                            return try proceed()
                        }
                        func __proceed() throws -> Any {

                            return x
                        }
                        let __rawResult = try __around(self, x, __proceed)
                        let __result = __rawResult as! T
                        return __result
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("generic async before — single type parameter")
    func genericAsyncBeforeSingleTypeParam() {
        assertMacroExpansion(
            """
            class C {
                @Advise(before: { (instance: C, x: Any) in })
                func f<T>(_ x: T) async -> T { return x }
            }
            """,
            expandedSource: """
                class C {
                    func f<T>(_ x: T) async -> T {
                        let __before = { (instance: C, x: Any) in
                        }
                        __before(self, x)
                        func __body() async -> T {
                            return x
                        }
                        let __result: T = await __body()
                        return __result
                    }
                }
                """,
            macros: testMacros
        )
    }

    @Test("@AdviseFunction generic — static method")
    func adviseFunctionGenericStaticMethod() {
        assertMacroExpansion(
            """
            enum E {
                @AdviseFunction(before: { (x: Any) in })
                static func f<T>(_ x: T) -> T { return x }
            }
            """,
            expandedSource: """
                enum E {
                    static func f<T>(_ x: T) -> T {
                        let __before = { (x: Any) in
                        }
                        __before(x)
                        let __result: T = {
                            return x
                        }()
                        return __result
                    }
                }
                """,
            macros: testMacros
        )
    }
}
