# swift-aspect-oriented-macro

[![Test](https://github.com/0x0c/swift-aspect-oriented-macro/actions/workflows/test.yml/badge.svg?event=push)](https://github.com/0x0c/swift-aspect-oriented-macro/actions/workflows/test.yml)

Compile-time Aspect-Oriented Programming for Swift, powered by function body macros (SE-0415 `BodyMacro`).

Attach `@Advise` to a method and pass closure-based advice. The macro rewrites the function body at compile time to weave in before / after / around logic. Function parameters are forwarded to advice closures as **concretely-typed positional arguments** via variadic generics (SE-0393) -- no `[Any]` arrays, no type erasure on parameters.

> [Japanese / &#26085;&#26412;&#35486;&#29256; (README-ja.md)](README-ja.md)

## Requirements

- Swift 6.0+
- macOS 14+ / iOS 17+ / tvOS 17+ / watchOS 10+

## Installation

```swift
// Package.swift
dependencies: [
    .package(url: "https://github.com/akiramatsuda/swift-aspect-oriented-macro.git", branch: "main"),
],
targets: [
    .target(
        name: "YourTarget",
        dependencies: [
            .product(name: "swift-aspect-oriented-macro", package: "swift-aspect-oriented-macro"),
        ]
    ),
]
```

## Quick start

```swift
import SwiftAspectOrientedMacro

final class Greeter {
    @Advise(
        before: { (instance: Greeter, name: String) in
            print("[before] greeting \(name)")
        }
    )
    func greet(_ name: String) -> String {
        return "Hello, \(name)!"
    }
}

let g = Greeter()
print(g.greet("World"))
// [before] greeting World
// Hello, World!
```

Closure parameter types must be written explicitly so the compiler can infer the macro's variadic generic type parameters (`each P` and `Instance`).

## Usage

### Instance methods: `@Advise`

List `instance` (which receives `self`) first, followed by the function parameters in each advice closure.

```swift
final class UserRepository {
    @Advise(
        before: { (instance: UserRepository, id: Int) in
            print("[LOG] findUser(byID: \(id))")
        },
        afterReturning: { (instance: UserRepository, id: Int, result: Any) in
            print("[LOG] returned \(result)")
        },
        afterThrowing: { (instance: UserRepository, id: Int, error: any Error) in
            print("[LOG] threw \(error)")
        }
    )
    func findUser(byID id: Int) throws -> User? {
        // ...
    }
}
```

### Static methods / free functions: `@AdviseFunction`

Same shape but without the `instance` parameter.

```swift
enum MathUtils {
    @AdviseFunction(
        afterReturning: { (n: Int, result: Any) in
            print("factorial(\(n)) = \(result)")
        }
    )
    static func factorial(_ n: Int) -> Int {
        (1...max(1, n)).reduce(1, *)
    }
}
```

### `around` -- retry example

The `proceed` closure wraps the original method body. Call it to execute, skip it to short-circuit, or call it multiple times for retry.

```swift
final class APIClient {
    @Advise(
        around: { (instance: APIClient, path: String, proceed: () throws -> Any) throws -> Any in
            for attempt in 1...3 {
                do { return try proceed() }
                catch { if attempt == 3 { throw error } }
            }
            fatalError("unreachable")
        }
    )
    func request(_ path: String) throws -> String {
        // network call
    }
}
```

### `around` -- performance measurement

```swift
final class DataService {
    @Advise(
        around: { (instance: DataService, url: URL, proceed: () throws -> Any) throws -> Any in
            let start = CFAbsoluteTimeGetCurrent()
            defer {
                let elapsed = CFAbsoluteTimeGetCurrent() - start
                print("[PERF] fetchData took \(String(format: "%.3f", elapsed))s")
            }
            return try proceed()
        }
    )
    func fetchData(from url: URL) throws -> Data {
        try Data(contentsOf: url)
    }
}
```

### `async` / `async throws` functions

`before`, `afterReturning`, `afterThrowing`, and `after` work on async functions without any changes -- the advice closures remain synchronous.

```swift
final class AsyncUserRepository {
    @Advise(
        before: { (instance: AsyncUserRepository, id: Int) in
            print("[LOG] findUser(byID: \(id))")
        },
        afterReturning: { (instance: AsyncUserRepository, id: Int, result: Any) in
            print("[LOG] returned \(result)")
        }
    )
    func findUser(byID id: Int) async throws -> User {
        // ...
    }
}
```

For `around`, the `proceed` closure becomes `async throws` and must be awaited. The same `around:` label is used -- the compiler selects the correct overload from the closure type.

### Generic functions

Generic functions are supported. Use `Any` for generic-typed parameters in advice closures, since the type parameter (e.g. `T`) is not in scope at the attribute site.

```swift
final class Repository {
    @Advise(
        before: { (instance: Repository, value: Any) in
            print("[LOG] save(\(value))")
        }
    )
    func save<T>(_ value: T) -> T {
        // ...
    }
}
```

The return type is preserved -- calling `save(42)` returns `Int`, not `Any`. For `around` advice, the result is cast back via `as! T` inside the expanded body.

```swift
final class AsyncAPIClient {
    @Advise(
        around: {
            (instance: AsyncAPIClient, path: String,
             proceed: () async throws -> Any) async throws -> Any in
            for attempt in 1...3 {
                do { return try await proceed() }
                catch { if attempt == 3 { throw error } }
            }
            fatalError("unreachable")
        }
    )
    func request(_ path: String) async throws -> String {
        // async network call
    }
}
```

## Advice types

| Advice | Closure signature | When it runs |
|---|---|---|
| `before` | `(Instance, P...) -> Void` | Before the body executes |
| `afterReturning` | `(Instance, P..., Any) -> Void` | After normal return (`result` is `Any`) |
| `afterThrowing` | `(Instance, P..., any Error) -> Void` | After a throw |
| `after` | `(Instance, P...) -> Void` | Always, success or failure (emitted as `defer`) |
| `around` | `(Instance, P..., () throws -> Any) throws -> Any` | Wraps the body; call `proceed` to execute |
| `around` (async) | `(Instance, P..., () async throws -> Any) async throws -> Any` | Same, for async functions |

- `P...` maps to the target function's parameter types via variadic generics
- `Instance` is the concrete type of `self` (instance methods only)
- `@AdviseFunction` omits the `Instance` parameter
- All closures are optional; at least one must be provided
- Explicit type annotations on closure parameters are **required** for type inference

## How it works

The `@Advise` macro is a `BodyMacro` that **replaces** the function body at compile time. For a method like:

```swift
@Advise(before: { (instance: C, x: Int) in print(x) })
func f(_ x: Int) -> Int { return x * 2 }
```

The macro expands roughly to:

```swift
func f(_ x: Int) -> Int {
    let __before = { (instance: C, x: Int) in print(x) }
    __before(self, x)
    let __result: Int = {
        return x * 2
    }()
    return __result
}
```

The original body is wrapped in an IIFE (Immediately Invoked Function Expression) -- a closure that is defined and called in one step (`{ ... }()`). This captures the result while keeping `self` implicitly available. For `around`, the body is wrapped in a nested function `__proceed()` and passed to the advice closure. For `after`, a `defer` block is emitted. For `throws` functions, a `do-catch` is generated when `afterThrowing` is present. For `async` functions, the body is wrapped in a nested `async` function instead of an IIFE, and `__proceed()` becomes `async throws`.

## Project structure

```
Sources/
  SwiftAspectOrientedMacro/  -- Public macro declarations (@Advise, @AdviseFunction)
  SwiftAOPMacros/       -- BodyMacro implementation (compiler plugin)
Examples/               -- Runnable examples (swift run SwiftAOPExamples)
Tests/
  SwiftAOPTests/        -- E2E tests (Swift Testing)
  SwiftAOPMacrosTests/  -- Macro expansion + diagnostic tests (assertMacroExpansion)
```

## Limitations (v1)

- `inout` / variadic parameters are not supported
- Only one body macro per method (Swift language constraint)
- `around`'s `proceed` return value and `afterReturning`'s `result` are `Any` (cast as needed)

## Running examples

```bash
swift run SwiftAOPExamples
```

## Running tests

```bash
# Xcode
xcodebuild test -scheme swift-aspect-oriented-macro
# or Cmd+U in Xcode

# Command line (requires Xcode)
swift test
```

## License

MIT
