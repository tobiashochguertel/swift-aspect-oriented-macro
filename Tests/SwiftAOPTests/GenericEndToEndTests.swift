import SwiftAspectOrientedMacro
import Testing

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
