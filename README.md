# SwiftAspectOrientedMacro

Aspect-Oriented Programming for Swift using function body macros (`BodyMacro`, SE-0415).

Attach `@Advise` to a method, pass closure-based advice, and the macro weaves before / after / around logic at compile time. Parameters are received as **concretely-typed positional arguments** via variadic generics -- no `[Any]` arrays.

> [Japanese version (README-ja.md)](README-ja.md)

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

## Usage

### Instance methods: `@Advise`

List the function parameters and `instance` (`self`) in the closure with **explicit type annotations**.

```swift
import SwiftAOP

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

Same as `@Advise` but without the `instance` parameter.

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

### `around` advice

Receives the original method body as a `proceed` closure, giving you full control over execution.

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
        // ...
    }
}
```

### Performance measurement

```swift
import Foundation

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
| `after` | `(P..., Instance) -> Void` | Always, success or failure (`defer`) |
| `around` | `(P..., Instance, () throws -> Any) throws -> Any` | Wraps the body (call `proceed` to execute) |

- `P...` maps to the target function's parameter types via variadic generics
- `Instance` is the type of `self` (instance methods only)
- `@AdviseFunction` omits the `Instance` parameter
- All closures are optional; at least one must be provided
- Explicit type annotations on closures are **required** for variadic generic inference

## Limitations (v1)

- `async` / `async throws` functions are not supported
- Generic functions are not supported
- `inout` / variadic parameters are not supported
- Only one macro per method (BodyMacro constraint)
- `around`'s `proceed` return value and `afterReturning`'s `result` are `Any` (cast as needed)

## Running Examples

```bash
swift run SwiftAOPExamples
```

## Running Tests

```bash
# Xcode
# Cmd+U

# Command line (requires Xcode installed)
swift test
```

## License

MIT
