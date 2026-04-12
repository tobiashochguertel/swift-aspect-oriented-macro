# SwiftAspectOrientedMacro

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
    .package(url: "https://github.com/akiramatsuda/SwiftAspectOrientedMacro.git", branch: "main"),
],
targets: [
    .target(
        name: "YourTarget",
        dependencies: [
            .product(name: "SwiftAOP", package: "SwiftAspectOrientedMacro"),
        ]
    ),
]
```

## Quick start

```swift
import SwiftAOP

final class Greeter {
    @Advise(
import SwiftAspectOrientedMacro { (name: String, instance: Greeter) in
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

List the function parameters followed by `instance` (which receives `self`) in each advice closure.

```swift
final class UserRepository {
    @Advise(
        before: { (id: Int, instance: UserRepository) in
            print("[LOG] findUser(byID: \(id))")
        },
        afterReturning: { (id: Int, instance: UserRepository, result: Any) in
            print("[LOG] returned \(result)")
        },
        afterThrowing: { (id: Int, instance: UserRepository, error: any Error) in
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
        around: { (path: String, instance: APIClient, proceed: () throws -> Any) throws -> Any in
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
        around: { (url: URL, instance: DataService, proceed: () throws -> Any) throws -> Any in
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

## Advice types

| Advice | Closure signature | When it runs |
|---|---|---|
| `before` | `(P..., Instance) -> Void` | Before the body executes |
| `afterReturning` | `(P..., Instance, Any) -> Void` | After normal return (`result` is `Any`) |
| `afterThrowing` | `(P..., Instance, any Error) -> Void` | After a throw |
| `after` | `(P..., Instance) -> Void` | Always, success or failure (emitted as `defer`) |
| `around` | `(P..., Instance, () throws -> Any) throws -> Any` | Wraps the body; call `proceed` to execute |

- `P...` maps to the target function's parameter types via variadic generics
- `Instance` is the concrete type of `self` (instance methods only)
- `@AdviseFunction` omits the `Instance` parameter
- All closures are optional; at least one must be provided
- Explicit type annotations on closure parameters are **required** for type inference

## How it works

The `@Advise` macro is a `BodyMacro` that **replaces** the function body at compile time. For a method like:

```swift
@Advise(before: { (x: Int, instance: C) in print(x) })
func f(_ x: Int) -> Int { return x * 2 }
```

The macro expands roughly to:

```swift
func f(_ x: Int) -> Int {
    let __before = { (x: Int, instance: C) in print(x) }
    __before(x, self)
    let __result: Int = {
        return x * 2
    }()
    return __result
}
```

For `around`, the original body is wrapped in a nested function `__proceed()` and passed to the advice closure. For `after`, a `defer` block is emitted. For `throws` functions, a `do-catch` is generated when `afterThrowing` is present.

## Project structure

```
Sources/
  SwiftAOP/             -- Public macro declarations (@Advise, @AdviseFunction)
  SwiftAOPMacros/       -- BodyMacro implementation (compiler plugin)
Examples/               -- Runnable examples (swift run SwiftAOPExamples)
Tests/
  SwiftAOPTests/        -- E2E tests (Swift Testing)
  SwiftAOPMacrosTests/  -- Macro expansion + diagnostic tests (assertMacroExpansion)
```

## Limitations (v1)

- `async` / `async throws` functions are not supported
- Generic functions (on the target side) are not supported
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
xcodebuild test -scheme SwiftAspectOrientedMacro
# or Cmd+U in Xcode

# Command line (requires Xcode)
swift test
```

## License

MIT
