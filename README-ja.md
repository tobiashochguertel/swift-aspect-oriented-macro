# SwiftAspectOrientedMacro

> [English version (README.md)](README.md)

Swift 6 function body macro (`BodyMacro`) による Aspect-Oriented Programming ライブラリ。

メソッドに `@Advise` を付けてクロージャを渡すだけで、before / after / around 等のアドバイスを宣言的に挿入できます。引数は `[Any]` ではなく **variadic generics で具体型のまま** 受け取ります。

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

クロージャの引数に関数パラメータと `instance` (`self`) を **明示的な型注釈付き** で列挙します。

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

`instance` パラメータなしで引数のみを受け取ります。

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

元のメソッド本体を `proceed` クロージャとして受け取り、実行タイミングを制御できます。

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

| Advice | Closure signature | Timing |
|---|---|---|
| `before` | `(P..., Instance) -> Void` | 本体実行前 |
| `afterReturning` | `(P..., Instance, Any) -> Void` | 正常終了後 (`result` は `Any`) |
| `afterThrowing` | `(P..., Instance, any Error) -> Void` | throw 後 |
| `after` | `(P..., Instance) -> Void` | 正常/異常を問わず必ず (`defer`) |
| `around` | `(P..., Instance, () throws -> Any) throws -> Any` | 本体をラップ (`proceed` で実行) |

- `P...` は対象関数のパラメータ型に対応する variadic generics
- `Instance` は `self` の型 (instance methods のみ)
- `@AdviseFunction` は `Instance` パラメータなし
- 全クロージャ optional、少なくとも 1 つ必要
- クロージャの型注釈は **必須** (variadic generics の型推論に必要)

## Limitations (v1)

- `async` / `async throws` 関数は非対応
- 対象関数自体のジェネリクスは非対応
- `inout` / 可変長パラメータは非対応
- 1 メソッドに 1 マクロ (BodyMacro の仕様)
- `around` の `proceed` 戻り値と `afterReturning` の `result` は `Any` (型キャストが必要)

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
