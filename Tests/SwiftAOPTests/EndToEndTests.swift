import XCTest
import SwiftAOP

enum TestError: Error, Equatable { case bang }

// MARK: - Test fixtures (declared outside the class for macro type inference)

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

// MARK: - Test cases

final class EndToEndTests: XCTestCase {

    func testBeforeAndAfterReturning() {
        let calc = T1_Calculator()
        let result = calc.add(2, 3)
        XCTAssertEqual(result, 5)
        XCTAssertEqual(calc.log, ["before(2,3)", "afterReturning(2,3)=5"])
    }

    func testVoidFunctionWithBeforeAndAfter() {
        let svc = T2_Service()
        svc.doWork()
        XCTAssertEqual(svc.log, ["before", "work", "after"])
    }

    func testThrowsWithAfterThrowingAndAfter() {
        let svc = T3_Service()
        XCTAssertThrowsError(try svc.fail()) { error in
            XCTAssertEqual(error as? TestError, .bang)
        }
        XCTAssertEqual(svc.log, ["before", "afterThrowing(bang)", "after"])
    }

    func testAroundModifiesReturnValue() throws {
        let svc = T4_Service()
        let result = try svc.compute(5)
        XCTAssertEqual(result, 60)
        XCTAssertEqual(svc.log, ["around-before", "around-after(6)"])
    }

    func testAdviseFunctionOnStaticMethod() {
        t5_staticLog = []
        let result = T5_MathUtils.multiply(3, 4)
        XCTAssertEqual(result, 12)
        XCTAssertEqual(t5_staticLog, ["static-before(3,4)"])
    }

    func testVoidThrowsAfterReturning() throws {
        let svc = T6_Service()
        try svc.doVoidWork()
        XCTAssertEqual(svc.log, ["work", "afterReturning", "after"])
    }

    func testAroundRetryWithMultipleProceedCalls() throws {
        let svc = T7_Service()
        let result = try svc.flaky()
        XCTAssertEqual(result, "ok")
        XCTAssertEqual(svc.attemptCount, 3)
    }

    func testZeroParameterInstanceMethod() {
        let svc = T8_Service()
        let result = svc.ping()
        XCTAssertEqual(result, "pong")
        XCTAssertEqual(svc.log, ["before"])
    }

    func testAroundSkipsBodyWhenProceedNotCalled() throws {
        let svc = T9_Service()
        let result = try svc.skipped()
        XCTAssertEqual(result, 42)
        XCTAssertFalse(svc.bodyCalled)
    }

    func testAdviseFunctionAroundOnStaticMethod() throws {
        t10_log = []
        let result = try T10_Utils.double(7)
        XCTAssertEqual(result, 14)
        XCTAssertEqual(t10_log, ["around-before", "around-after(14)"])
    }

    func testFullAdviceSetSuccessPath() throws {
        let svc = T11_Service()
        let result = try svc.process(42)
        XCTAssertEqual(result, "result-42")
        XCTAssertEqual(svc.log, ["before(42)", "afterReturning(result-42)", "after"])
    }

    func testFullAdviceSetFailurePath() {
        let svc = T12_Service()
        do { try svc.boom() } catch {}
        XCTAssertEqual(svc.log, ["before", "afterThrowing(bang)", "after"])
    }
}
