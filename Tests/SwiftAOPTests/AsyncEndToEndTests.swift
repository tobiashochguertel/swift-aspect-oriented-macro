import SwiftAspectOrientedMacro
import Testing

// MARK: - Async test fixtures

final class TA1_Calculator: @unchecked Sendable {
    var log: [String] = []

    @Advise(
        before: { (instance: TA1_Calculator, a: Int, b: Int) in
            instance.log.append("before(\(a),\(b))")
        },
        afterReturning: { (instance: TA1_Calculator, a: Int, b: Int, result: Any) in
            instance.log.append("afterReturning(\(a),\(b))=\(result)")
        }
    )
    func add(_ a: Int, _ b: Int) async -> Int {
        return a + b
    }
}

final class TA2_Service: @unchecked Sendable {
    var log: [String] = []

    @Advise(
        before: { (instance: TA2_Service) in
            instance.log.append("before")
        },
        after: { (instance: TA2_Service) in
            instance.log.append("after")
        }
    )
    func doWork() async {
        log.append("work")
    }
}

final class TA3_Service: @unchecked Sendable {
    var log: [String] = []

    @Advise(
        before: { (instance: TA3_Service) in
            instance.log.append("before")
        },
        afterThrowing: { (instance: TA3_Service, error: any Error) in
            instance.log.append("afterThrowing(\(error))")
        },
        after: { (instance: TA3_Service) in
            instance.log.append("after")
        }
    )
    func fail() async throws {
        throw TestError.bang
    }
}

final class TA4_Service: @unchecked Sendable {
    var log: [String] = []

    @Advise(
        around: {
            (instance: TA4_Service, x: Int, proceed: () async throws -> Any) async throws -> Any in
            instance.log.append("around-before")
            let result = try await proceed()
            instance.log.append("around-after(\(result))")
            return (result as! Int) * 10
        }
    )
    func compute(_ x: Int) async throws -> Int {
        return x + 1
    }
}

final class TA5_Service: @unchecked Sendable {
    var attemptCount = 0

    @Advise(
        around: { (instance: TA5_Service, proceed: () async throws -> Any) async throws -> Any in
            for i in 1...3 {
                instance.attemptCount = i
                do { return try await proceed() } catch { if i == 3 { throw error } }
            }
            fatalError("unreachable")
        }
    )
    func flaky() async throws -> String {
        if attemptCount < 3 { throw TestError.bang }
        return "ok"
    }
}

final class TA6_Service: @unchecked Sendable {
    var bodyCalled = false

    @Advise(
        around: { (_: TA6_Service, _: () async throws -> Any) async throws -> Any in
            return 42
        }
    )
    func skipped() async throws -> Int {
        bodyCalled = true
        return 0
    }
}

nonisolated(unsafe) var ta7_staticLog: [String] = []

enum TA7_MathUtils {
    @AdviseFunction(
        before: { (a: Int, b: Int) in
            ta7_staticLog.append("static-before(\(a),\(b))")
        }
    )
    static func multiply(_ a: Int, _ b: Int) async -> Int {
        return a * b
    }
}

final class TA8_Service: @unchecked Sendable {
    var log: [String] = []

    @Advise(
        before: { (instance: TA8_Service, x: Int) in
            instance.log.append("before(\(x))")
        },
        around: {
            (instance: TA8_Service, x: Int, proceed: () async throws -> Any) async throws -> Any in
            instance.log.append("around-before")
            let result = try await proceed()
            instance.log.append("around-after(\(result))")
            return result
        }
    )
    func compute(_ x: Int) async throws -> Int {
        return x * 2
    }
}

final class TA9_Service: @unchecked Sendable {
    var log: [String] = []

    @Advise(
        afterReturning: { (instance: TA9_Service, result: Any) in
            instance.log.append("afterReturning(\(result))")
        },
        around: { (instance: TA9_Service, proceed: () async throws -> Any) async throws -> Any in
            instance.log.append("around-before")
            let result = try await proceed()
            instance.log.append("around-after(\(result))")
            return (result as! Int) + 100
        }
    )
    func getValue() async throws -> Int {
        return 42
    }
}

// MARK: - Async tests

@Suite("Async end-to-end")
struct AsyncEndToEndTests {

    @Test("async before + afterReturning on instance method")
    func asyncBeforeAndAfterReturning() async {
        let calc = TA1_Calculator()
        let result = await calc.add(2, 3)
        #expect(result == 5)
        #expect(calc.log == ["before(2,3)", "afterReturning(2,3)=5"])
    }

    @Test("async Void function with before + after")
    func asyncVoidFunctionWithBeforeAndAfter() async {
        let svc = TA2_Service()
        await svc.doWork()
        #expect(svc.log == ["before", "work", "after"])
    }

    @Test("async throws + afterThrowing + after")
    func asyncThrowsWithAfterThrowingAndAfter() async {
        let svc = TA3_Service()
        await #expect(throws: TestError.self) { try await svc.fail() }
        #expect(svc.log == ["before", "afterThrowing(bang)", "after"])
    }

    @Test("async around modifies return value")
    func asyncAroundModifiesReturnValue() async throws {
        let svc = TA4_Service()
        let result = try await svc.compute(5)
        #expect(result == 60)
        #expect(svc.log == ["around-before", "around-after(6)"])
    }

    @Test("async around retry with multiple proceed calls")
    func asyncAroundRetryWithMultipleProceedCalls() async throws {
        let svc = TA5_Service()
        let result = try await svc.flaky()
        #expect(result == "ok")
        #expect(svc.attemptCount == 3)
    }

    @Test("async around skips body when proceed not called")
    func asyncAroundSkipsBodyWhenProceedNotCalled() async throws {
        let svc = TA6_Service()
        let result = try await svc.skipped()
        #expect(result == 42)
        #expect(svc.bodyCalled == false)
    }

    @Test("@AdviseFunction async on static method")
    func adviseFunctionAsyncOnStaticMethod() async {
        ta7_staticLog = []
        let result = await TA7_MathUtils.multiply(3, 4)
        #expect(result == 12)
        #expect(ta7_staticLog == ["static-before(3,4)"])
    }

    @Test("async before + around — execution order")
    func asyncBeforeAndAroundExecutionOrder() async throws {
        let svc = TA8_Service()
        let result = try await svc.compute(5)
        #expect(result == 10)
        #expect(svc.log == ["before(5)", "around-before", "around-after(10)"])
    }

    @Test("async around + afterReturning — execution order")
    func asyncAroundAndAfterReturningExecutionOrder() async throws {
        let svc = TA9_Service()
        let result = try await svc.getValue()
        #expect(result == 142)
        #expect(svc.log == ["around-before", "around-after(42)", "afterReturning(142)"])
    }
}
