import SwiftAspectOrientedMacro
import Testing

enum TestError: Error, Equatable { case bang }

// MARK: - Test fixtures

final class T1_Calculator {
    var log: [String] = []

    @Advise(
        before: { (instance: T1_Calculator, a: Int, b: Int) in
            instance.log.append("before(\(a),\(b))")
        },
        afterReturning: { (instance: T1_Calculator, a: Int, b: Int, result: Any) in
            instance.log.append("afterReturning(\(a),\(b))=\(result)")
        }
    )
    func add(_ a: Int, _ b: Int) -> Int {
        return a + b
    }
}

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

final class T4_Service {
    var log: [String] = []

    @Advise(
        around: { (instance: T4_Service, x: Int, proceed: () throws -> Any) throws -> Any in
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

enum ServiceError: Error {
    case someError
}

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
    func doVoidWork() {
        log.append("work")
    }
}

final class T7_Service {
    var attemptCount = 0

    @Advise(
        around: { (instance: T7_Service, proceed: () throws -> Any) throws -> Any in
            for i in 1...3 {
                instance.attemptCount = i
                do { return try proceed() } catch { if i == 3 { throw error } }
            }
            fatalError("unreachable")
        }
    )
    func flaky() throws -> String {
        if attemptCount < 3 { throw TestError.bang }
        return "ok"
    }
}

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

final class T9_Service {
    var bodyCalled = false

    @Advise(
        around: { (_: T9_Service, _: () throws -> Any) throws -> Any in
            return 42
        }
    )
    func skipped() throws -> Int {
        bodyCalled = true
        return 0
    }
}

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

final class T11_Service {
    var log: [String] = []

    @Advise(
        before: { (instance: T11_Service, x: Int) in
            instance.log.append("before(\(x))")
        },
        afterReturning: { (instance: T11_Service, x: Int, result: Any) in
            instance.log.append("afterReturning(\(result))")
        },
        afterThrowing: { (instance: T11_Service, x: Int, error: any Error) in
            instance.log.append("afterThrowing(\(error))")
        },
        after: { (instance: T11_Service, x: Int) in
            instance.log.append("after")
        }
    )
    func process(_ x: Int) -> String {
        return "result-\(x)"
    }
}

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

// MARK: - Additional test fixtures

nonisolated(unsafe) var t13_log: [String] = []

enum T13_Service {
    @AdviseFunction(
        afterThrowing: { (error: any Error) in
            t13_log.append("afterThrowing(\(error))")
        },
        after: { () in
            t13_log.append("after")
        }
    )
    static func fail() throws {
        throw TestError.bang
    }
}

nonisolated(unsafe) var t14_log: [String] = []

enum T14_Service {
    @AdviseFunction(
        after: { () in
            t14_log.append("after")
        }
    )
    static func doWork() {
        t14_log.append("work")
    }
}

nonisolated(unsafe) var t15_log: [String] = []

enum T15_Service {
    @AdviseFunction(
        before: { (x: Int) in
            t15_log.append("before(\(x))")
        },
        afterReturning: { (x: Int, result: Any) in
            t15_log.append("afterReturning(\(result))")
        },
        afterThrowing: { (x: Int, error: any Error) in
            t15_log.append("afterThrowing(\(error))")
        },
        after: { (x: Int) in
            t15_log.append("after")
        }
    )
    static func process(_ x: Int) -> String {
        return "result-\(x)"
    }
}

nonisolated(unsafe) var t16_log: [String] = []

enum T16_Service {
    @AdviseFunction(
        before: { () in
            t16_log.append("before")
        },
        afterReturning: { (result: Any) in
            t16_log.append("afterReturning")
        },
        afterThrowing: { (error: any Error) in
            t16_log.append("afterThrowing(\(error))")
        },
        after: { () in
            t16_log.append("after")
        }
    )
    static func boom() throws {
        throw TestError.bang
    }
}

nonisolated(unsafe) var t17_log: [String] = []

enum T17_Service {
    @AdviseFunction(
        before: { (a: Int, b: String, c: Bool) in
            t17_log.append("before(\(a),\(b),\(c))")
        }
    )
    static func f(_ a: Int, _ b: String, _ c: Bool) -> String {
        return "\(a)-\(b)-\(c)"
    }
}

nonisolated(unsafe) var t18_log: [String] = []

enum T18_Service {
    @AdviseFunction(
        before: { () in
            t18_log.append("before")
        }
    )
    static func ping() -> String {
        return "pong"
    }
}

final class T19_Service {
    var log: [String] = []

    @Advise(
        before: { (instance: T19_Service, x: Int) in
            instance.log.append("before(\(x))")
        },
        around: { (instance: T19_Service, x: Int, proceed: () throws -> Any) throws -> Any in
            instance.log.append("around-before")
            let result = try proceed()
            instance.log.append("around-after(\(result))")
            return result
        }
    )
    func compute(_ x: Int) throws -> Int {
        return x * 2
    }
}

final class T20_Service {
    var log: [String] = []

    @Advise(
        afterReturning: { (instance: T20_Service, result: Any) in
            instance.log.append("afterReturning(\(result))")
        },
        around: { (instance: T20_Service, proceed: () throws -> Any) throws -> Any in
            instance.log.append("around-before")
            let result = try proceed()
            instance.log.append("around-after(\(result))")
            return (result as! Int) + 100
        }
    )
    func getValue() throws -> Int {
        return 42
    }
}

// MARK: - Tests

@Suite("End-to-end")
struct EndToEndTests {

    @Test("before + afterReturning on instance method")
    func beforeAndAfterReturning() {
        let calc = T1_Calculator()
        let result = calc.add(2, 3)
        #expect(result == 5)
        #expect(calc.log == ["before(2,3)", "afterReturning(2,3)=5"])
    }

    @Test("Void function with before + after")
    func voidFunctionWithBeforeAndAfter() {
        let svc = T2_Service()
        svc.doWork()
        #expect(svc.log == ["before", "work", "after"])
    }

    @Test("throws + afterThrowing + after")
    func throwsWithAfterThrowingAndAfter() {
        let svc = T3_Service()
        #expect(throws: TestError.self) { try svc.fail() }
        #expect(svc.log == ["before", "afterThrowing(bang)", "after"])
    }

    @Test("around modifies return value")
    func aroundModifiesReturnValue() throws {
        let svc = T4_Service()
        let result = try svc.compute(5)
        #expect(result == 60)
        #expect(svc.log == ["around-before", "around-after(6)"])
    }

    @Test("@AdviseFunction on static method")
    func adviseFunctionOnStaticMethod() {
        t5_staticLog = []
        let result = T5_MathUtils.multiply(3, 4)
        #expect(result == 12)
        #expect(t5_staticLog == ["static-before(3,4)"])
    }

    @Test("Void + afterReturning")
    func voidAfterReturning() {
        let svc = T6_Service()
        svc.doVoidWork()
        #expect(svc.log == ["work", "afterReturning", "after"])
    }

    @Test("around retry with multiple proceed calls")
    func aroundRetryWithMultipleProceedCalls() throws {
        let svc = T7_Service()
        let result = try svc.flaky()
        #expect(result == "ok")
        #expect(svc.attemptCount == 3)
    }

    @Test("Zero-parameter instance method")
    func zeroParameterInstanceMethod() {
        let svc = T8_Service()
        let result = svc.ping()
        #expect(result == "pong")
        #expect(svc.log == ["before"])
    }

    @Test("around skips body when proceed not called")
    func aroundSkipsBodyWhenProceedNotCalled() throws {
        let svc = T9_Service()
        let result = try svc.skipped()
        #expect(result == 42)
        #expect(svc.bodyCalled == false)
    }

    @Test("@AdviseFunction around on static method")
    func adviseFunctionAroundOnStaticMethod() throws {
        t10_log = []
        let result = try T10_Utils.double(7)
        #expect(result == 14)
        #expect(t10_log == ["around-before", "around-after(14)"])
    }

    @Test("Full advice set — success path")
    func fullAdviceSetSuccessPath() {
        let svc = T11_Service()
        let result = svc.process(42)
        #expect(result == "result-42")
        #expect(svc.log == ["before(42)", "afterReturning(result-42)", "after"])
    }

    @Test("Full advice set — failure path")
    func fullAdviceSetFailurePath() {
        let svc = T12_Service()
        do { try svc.boom() } catch {}
        #expect(svc.log == ["before", "afterThrowing(bang)", "after"])
    }

    // MARK: - Additional @AdviseFunction tests

    @Test("@AdviseFunction — afterThrowing + after on static throws")
    func adviseFunctionAfterThrowingAndAfter() {
        t13_log = []
        #expect(throws: TestError.self) { try T13_Service.fail() }
        #expect(t13_log == ["afterThrowing(bang)", "after"])
    }

    @Test("@AdviseFunction — after on static method")
    func adviseFunctionAfter() {
        t14_log = []
        T14_Service.doWork()
        #expect(t14_log == ["work", "after"])
    }

    @Test("@AdviseFunction — full advice set success path")
    func adviseFunctionFullAdviceSuccess() {
        t15_log = []
        let result = T15_Service.process(42)
        #expect(result == "result-42")
        #expect(t15_log == ["before(42)", "afterReturning(result-42)", "after"])
    }

    @Test("@AdviseFunction — full advice set failure path")
    func adviseFunctionFullAdviceFailure() {
        t16_log = []
        do { try T16_Service.boom() } catch {}
        #expect(t16_log == ["before", "afterThrowing(bang)", "after"])
    }

    @Test("@AdviseFunction — multiple parameters correct order")
    func adviseFunctionMultipleParams() {
        t17_log = []
        let result = T17_Service.f(1, "hello", true)
        #expect(result == "1-hello-true")
        #expect(t17_log == ["before(1,hello,true)"])
    }

    @Test("@AdviseFunction — zero parameters")
    func adviseFunctionZeroParams() {
        t18_log = []
        let result = T18_Service.ping()
        #expect(result == "pong")
        #expect(t18_log == ["before"])
    }

    @Test("before + around — execution order")
    func beforeAndAroundExecutionOrder() throws {
        let svc = T19_Service()
        let result = try svc.compute(5)
        #expect(result == 10)
        #expect(svc.log == ["before(5)", "around-before", "around-after(10)"])
    }

    @Test("around + afterReturning — execution order")
    func aroundAndAfterReturningExecutionOrder() throws {
        let svc = T20_Service()
        let result = try svc.getValue()
        #expect(result == 142)
        #expect(svc.log == ["around-before", "around-after(42)", "afterReturning(142)"])
    }
}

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

// MARK: - Generic test fixtures

final class TG1_Service {
    var log: [String] = []

    @Advise(
        before: { (instance: TG1_Service, x: Any) in
            instance.log.append("before(\(x))")
        },
        afterReturning: { (instance: TG1_Service, x: Any, result: Any) in
            instance.log.append("afterReturning(\(result))")
        }
    )
    func identity<T>(_ x: T) -> T {
        return x
    }
}

final class TG2_Service {
    var log: [String] = []

    @Advise(
        around: { (instance: TG2_Service, x: Any, proceed: () throws -> Any) throws -> Any in
            instance.log.append("around-before(\(x))")
            let result = try proceed()
            instance.log.append("around-after(\(result))")
            return result
        }
    )
    func identity<T>(_ x: T) throws -> T {
        return x
    }
}

nonisolated(unsafe) var tg3_log: [String] = []

enum TG3_Service {
    @AdviseFunction(
        before: { (x: Any) in
            tg3_log.append("before(\(x))")
        }
    )
    static func wrap<T>(_ x: T) -> [T] {
        return [x]
    }
}

final class TG4_Service: @unchecked Sendable {
    var log: [String] = []

    @Advise(
        before: { (instance: TG4_Service, x: Any) in
            instance.log.append("before(\(x))")
        }
    )
    func identity<T>(_ x: T) async -> T {
        return x
    }
}

// MARK: - Generic tests

@Suite("Generic end-to-end")
struct GenericEndToEndTests {

    @Test("generic identity — Int")
    func genericIdentityInt() {
        let svc = TG1_Service()
        let result = svc.identity(42)
        #expect(result == 42)
        #expect(svc.log == ["before(42)", "afterReturning(42)"])
    }

    @Test("generic identity — String")
    func genericIdentityString() {
        let svc = TG1_Service()
        let result = svc.identity("hello")
        #expect(result == "hello")
        #expect(svc.log == ["before(hello)", "afterReturning(hello)"])
    }

    @Test("generic around — preserves type")
    func genericAroundPreservesType() throws {
        let svc = TG2_Service()
        let result: Int = try svc.identity(99)
        #expect(result == 99)
        #expect(svc.log == ["around-before(99)", "around-after(99)"])
    }

    @Test("generic @AdviseFunction — static method")
    func genericAdviseFunctionStatic() {
        tg3_log = []
        let result = TG3_Service.wrap("test")
        #expect(result == ["test"])
        #expect(tg3_log == ["before(test)"])
    }

    @Test("generic async identity")
    func genericAsyncIdentity() async {
        let svc = TG4_Service()
        let result = await svc.identity(3.14)
        #expect(result == 3.14)
        #expect(svc.log == ["before(3.14)"])
    }
}
