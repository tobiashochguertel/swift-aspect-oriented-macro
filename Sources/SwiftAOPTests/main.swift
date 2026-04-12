import SwiftAOP

// ================================================================
// SwiftAOP E2E Tests
//
// Validates all advice types, method forms, and edge cases by
// running the expanded macro code at runtime.
// ================================================================

nonisolated(unsafe) var failures: [String] = []
nonisolated(unsafe) var testCount = 0

func test(_ name: String, body: () throws -> Void) {
    testCount += 1
    do {
        try body()
        print("  ok: \(name)")
    } catch {
        let msg = "FAIL #\(testCount) \(name): \(error)"
        failures.append(msg)
        print("  \(msg)")
    }
}

struct Failure: Error {
    let message: String
    init(_ message: String) { self.message = message }
}

func expect<T: Equatable>(_ actual: T, _ expected: T, _ label: String = "") throws {
    guard actual == expected else {
        throw Failure("\(label) expected \(expected), got \(actual)")
    }
}

enum TestError: Error, Equatable { case bang }

// ────────────────────────────────────────────────────────────────
// 1. Instance method: before + afterReturning (non-Void, non-throws)
// ────────────────────────────────────────────────────────────────
final class T1_Calculator {
    var log: [String] = []

    @Advise(
        before: { (a: Int, b: Int, instance: T1_Calculator) in
            instance.log.append("before(\(a),\(b))")
        },
        afterReturning: { (a: Int, b: Int, instance: T1_Calculator, result: Any) in
            instance.log.append("afterReturning(\(a),\(b))=\(result)")
        }
    )
    func add(_ a: Int, _ b: Int) -> Int {
        return a + b
    }
}

test("before + afterReturning on instance method") {
    let calc = T1_Calculator()
    let result = calc.add(2, 3)
    try expect(result, 5, "result")
    try expect(calc.log, ["before(2,3)", "afterReturning(2,3)=5"], "log")
}

// ────────────────────────────────────────────────────────────────
// 2. Instance method: Void with before + after
// ────────────────────────────────────────────────────────────────
final class T2_Service {
    var log: [String] = []

    @Advise(
        before: { (instance: T2_Service) in
            instance.log.append("before")
        },
        after: { (instance: T2_Service) in
            instance.log.append("after")
        }
    )
    func doWork() {
        log.append("work")
    }
}

test("Void function with before + after") {
    let svc = T2_Service()
    svc.doWork()
    try expect(svc.log, ["before", "work", "after"], "log")
}

// ────────────────────────────────────────────────────────────────
// 3. Instance method: throws + afterThrowing + after
// ────────────────────────────────────────────────────────────────
final class T3_Service {
    var log: [String] = []

    @Advise(
        before: { (instance: T3_Service) in
            instance.log.append("before")
        },
        afterThrowing: { (instance: T3_Service, error: any Error) in
            instance.log.append("afterThrowing(\(error))")
        },
        after: { (instance: T3_Service) in
            instance.log.append("after")
        }
    )
    func fail() throws {
        throw TestError.bang
    }
}

test("throws + afterThrowing + after") {
    let svc = T3_Service()
    do {
        try svc.fail()
        throw Failure("should have thrown")
    } catch is TestError {}
    try expect(svc.log, ["before", "afterThrowing(bang)", "after"], "log")
}

// ────────────────────────────────────────────────────────────────
// 4. Instance method: around (non-Void, throws) — modifies result
// ────────────────────────────────────────────────────────────────
final class T4_Service {
    var log: [String] = []

    @Advise(
        around: { (x: Int, instance: T4_Service, proceed: () throws -> Any) throws -> Any in
            instance.log.append("around-before")
            let result = try proceed()
            instance.log.append("around-after(\(result))")
            return (result as! Int) * 10
        }
    )
    func compute(_ x: Int) throws -> Int {
        return x + 1
    }
}

test("around modifies return value") {
    let svc = T4_Service()
    let result = try! svc.compute(5)
    try expect(result, 60, "result")
    try expect(svc.log, ["around-before", "around-after(6)"], "log")
}

// ────────────────────────────────────────────────────────────────
// 5. Static method: @AdviseFunction + before
// ────────────────────────────────────────────────────────────────
nonisolated(unsafe) var t5_staticLog: [String] = []

enum T5_MathUtils {
    @AdviseFunction(
        before: { (a: Int, b: Int) in
            t5_staticLog.append("static-before(\(a),\(b))")
        }
    )
    static func multiply(_ a: Int, _ b: Int) -> Int {
        return a * b
    }
}

test("@AdviseFunction on static method") {
    t5_staticLog = []
    let result = T5_MathUtils.multiply(3, 4)
    try expect(result, 12, "result")
    try expect(t5_staticLog, ["static-before(3,4)"], "log")
}

// ────────────────────────────────────────────────────────────────
// 6. Void + throws + afterReturning
// ────────────────────────────────────────────────────────────────
final class T6_Service {
    var log: [String] = []

    @Advise(
        afterReturning: { (instance: T6_Service, result: Any) in
            instance.log.append("afterReturning")
        },
        after: { (instance: T6_Service) in
            instance.log.append("after")
        }
    )
    func doVoidWork() throws {
        log.append("work")
    }
}

test("Void + throws + afterReturning") {
    let svc = T6_Service()
    try! svc.doVoidWork()
    try expect(svc.log, ["work", "afterReturning", "after"], "log")
}

// ────────────────────────────────────────────────────────────────
// 7. around with retry (proceed called multiple times)
// ────────────────────────────────────────────────────────────────
final class T7_Service {
    var attemptCount = 0

    @Advise(
        around: { (instance: T7_Service, proceed: () throws -> Any) throws -> Any in
            for i in 1...3 {
                instance.attemptCount = i
                do { return try proceed() }
                catch { if i == 3 { throw error } }
            }
            fatalError("unreachable")
        }
    )
    func flaky() throws -> String {
        if attemptCount < 3 { throw TestError.bang }
        return "ok"
    }
}

test("around retry with multiple proceed calls") {
    let svc = T7_Service()
    let result = try! svc.flaky()
    try expect(result, "ok", "result")
    try expect(svc.attemptCount, 3, "attemptCount")
}

// ────────────────────────────────────────────────────────────────
// 8. Zero-parameter instance method
// ────────────────────────────────────────────────────────────────
final class T8_Service {
    var log: [String] = []

    @Advise(
        before: { (instance: T8_Service) in
            instance.log.append("before")
        }
    )
    func ping() -> String {
        return "pong"
    }
}

test("Zero-parameter instance method") {
    let svc = T8_Service()
    let result = svc.ping()
    try expect(result, "pong", "result")
    try expect(svc.log, ["before"], "log")
}

// ────────────────────────────────────────────────────────────────
// 9. around skips body when proceed is not called
// ────────────────────────────────────────────────────────────────
final class T9_Service {
    var bodyCalled = false

    @Advise(
        around: { (_: T9_Service, _: () throws -> Any) throws -> Any in
            return 42  // never calls proceed
        }
    )
    func skipped() throws -> Int {
        bodyCalled = true
        return 0
    }
}

test("around skips body when proceed not called") {
    let svc = T9_Service()
    let result = try! svc.skipped()
    try expect(result, 42, "result")
    try expect(svc.bodyCalled, false, "bodyCalled")
}

// ────────────────────────────────────────────────────────────────
// 10. @AdviseFunction on static method: around
// ────────────────────────────────────────────────────────────────
nonisolated(unsafe) var t10_log: [String] = []

enum T10_Utils {
    @AdviseFunction(
        around: { (x: Int, proceed: () throws -> Any) throws -> Any in
            t10_log.append("around-before")
            let r = try proceed()
            t10_log.append("around-after(\(r))")
            return r
        }
    )
    static func double(_ x: Int) throws -> Int {
        return x * 2
    }
}

test("@AdviseFunction around on static method") {
    t10_log = []
    let result = try! T10_Utils.double(7)
    try expect(result, 14, "result")
    try expect(t10_log, ["around-before", "around-after(14)"], "log")
}

// ────────────────────────────────────────────────────────────────
// 11. Full advice set: before + afterReturning + afterThrowing + after
//     (success path)
// ────────────────────────────────────────────────────────────────
final class T11_Service {
    var log: [String] = []

    @Advise(
        before: { (x: Int, instance: T11_Service) in
            instance.log.append("before(\(x))")
        },
        afterReturning: { (x: Int, instance: T11_Service, result: Any) in
            instance.log.append("afterReturning(\(result))")
        },
        afterThrowing: { (x: Int, instance: T11_Service, error: any Error) in
            instance.log.append("afterThrowing(\(error))")
        },
        after: { (x: Int, instance: T11_Service) in
            instance.log.append("after")
        }
    )
    func process(_ x: Int) throws -> String {
        return "result-\(x)"
    }
}

test("Full advice set — success path") {
    let svc = T11_Service()
    let result = try! svc.process(42)
    try expect(result, "result-42", "result")
    try expect(svc.log, ["before(42)", "afterReturning(result-42)", "after"], "log")
}

// ────────────────────────────────────────────────────────────────
// 12. Full advice set — failure path
// ────────────────────────────────────────────────────────────────
final class T12_Service {
    var log: [String] = []

    @Advise(
        before: { (instance: T12_Service) in
            instance.log.append("before")
        },
        afterReturning: { (instance: T12_Service, result: Any) in
            instance.log.append("afterReturning")
        },
        afterThrowing: { (instance: T12_Service, error: any Error) in
            instance.log.append("afterThrowing(\(error))")
        },
        after: { (instance: T12_Service) in
            instance.log.append("after")
        }
    )
    func boom() throws {
        throw TestError.bang
    }
}

test("Full advice set — failure path") {
    let svc = T12_Service()
    do { try svc.boom() } catch {}
    try expect(svc.log, ["before", "afterThrowing(bang)", "after"], "log")
}

// ════════════════════════════════════════════════════════════════
// Summary
// ════════════════════════════════════════════════════════════════
print("\nRan \(testCount) tests")
if failures.isEmpty {
    print("All tests passed.")
} else {
    print("\(failures.count) failure(s):")
    for f in failures { print("  \(f)") }
    fatalError("Tests failed")
}
