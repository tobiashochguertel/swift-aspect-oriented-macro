/// Attaches aspect-oriented advice closures to an instance method body.
///
/// Each advice closure receives the instance (`self`) as the first argument,
/// followed by the function's parameters as concretely-typed positional arguments.
///
/// `each P` and `Instance` are inferred from the closure's explicit parameter
/// types. `afterReturning` and `around` use `Any` for the return value;
/// cast as needed.
///
/// Example:
///
/// ```swift
/// final class Calculator {
///     @Advise(
///         before: { (instance: Calculator, a: Int, b: Int) in
///             print("add(\(a), \(b))")
///         }
///     )
///     func add(_ a: Int, _ b: Int) -> Int {
///         return a + b
///     }
/// }
/// ```
///
/// All closures are optional; at least one must be provided.
@attached(body)
public macro Advise<each P, Instance>(
    before: ((Instance, repeat each P) -> Void)? = nil,
    afterReturning: ((Instance, repeat each P, Any) -> Void)? = nil,
    afterThrowing: ((Instance, repeat each P, any Error) -> Void)? = nil,
    after: ((Instance, repeat each P) -> Void)? = nil
) = #externalMacro(module: "SwiftAOPMacros", type: "AdviseMacro")

@attached(body)
public macro Advise<each P, Instance>(
    before: ((Instance, repeat each P) -> Void)? = nil,
    afterReturning: ((Instance, repeat each P, Any) -> Void)? = nil,
    afterThrowing: ((Instance, repeat each P, any Error) -> Void)? = nil,
    after: ((Instance, repeat each P) -> Void)? = nil,
    around: ((Instance, repeat each P, () throws -> Any) throws -> Any)
) = #externalMacro(module: "SwiftAOPMacros", type: "AdviseMacro")

@attached(body)
public macro Advise<each P, Instance>(
    before: ((Instance, repeat each P) -> Void)? = nil,
    afterReturning: ((Instance, repeat each P, Any) -> Void)? = nil,
    afterThrowing: ((Instance, repeat each P, any Error) -> Void)? = nil,
    after: ((Instance, repeat each P) -> Void)? = nil,
    around: ((Instance, repeat each P, () async throws -> Any) async throws -> Any)
) = #externalMacro(module: "SwiftAOPMacros", type: "AdviseMacro")

/// Same as `@Advise` but for `static`/`class` methods or free functions.
///
/// The advice closures do **not** receive an instance parameter.
///
/// Example:
///
/// ```swift
/// enum MathUtils {
///     @AdviseFunction(
///         before: { (a: Int, b: Int) in
///             print("multiply(\(a), \(b))")
///         }
///     )
///     static func multiply(_ a: Int, _ b: Int) -> Int {
///         return a * b
///     }
/// }
/// ```
@attached(body)
public macro AdviseFunction<each P>(
    before: ((repeat each P) -> Void)? = nil,
    afterReturning: ((repeat each P, Any) -> Void)? = nil,
    afterThrowing: ((repeat each P, any Error) -> Void)? = nil,
    after: ((repeat each P) -> Void)? = nil
) = #externalMacro(module: "SwiftAOPMacros", type: "AdviseFunctionMacro")

@attached(body)
public macro AdviseFunction<each P>(
    before: ((repeat each P) -> Void)? = nil,
    afterReturning: ((repeat each P, Any) -> Void)? = nil,
    afterThrowing: ((repeat each P, any Error) -> Void)? = nil,
    after: ((repeat each P) -> Void)? = nil,
    around: ((repeat each P, () throws -> Any) throws -> Any)
) = #externalMacro(module: "SwiftAOPMacros", type: "AdviseFunctionMacro")

@attached(body)
public macro AdviseFunction<each P>(
    before: ((repeat each P) -> Void)? = nil,
    afterReturning: ((repeat each P, Any) -> Void)? = nil,
    afterThrowing: ((repeat each P, any Error) -> Void)? = nil,
    after: ((repeat each P) -> Void)? = nil,
    around: ((repeat each P, () async throws -> Any) async throws -> Any)
) = #externalMacro(module: "SwiftAOPMacros", type: "AdviseFunctionMacro")
