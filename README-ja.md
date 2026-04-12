# swift-aspect-oriented-macro

[![Test](https://github.com/0x0c/swift-aspect-oriented-macro/actions/workflows/test.yml/badge.svg?event=push)](https://github.com/0x0c/swift-aspect-oriented-macro/actions/workflows/test.yml)

Swift の関数ボディマクロ (SE-0415 `BodyMacro`) によるコンパイル時アスペクト指向プログラミングライブラリ。

メソッドに `@Advise` を付けてクロージャを渡すだけで、before / after / around 等のアドバイスをコンパイル時に織り込みます。関数引数は variadic generics (SE-0393) により **具体型のまま位置引数として** アドバイスクロージャに渡されます。`[Any]` 配列やパラメータの型消去はありません。

> [English version (README.md)](README.md)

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

クロージャの引数には **明示的な型注釈** が必要です。これによりコンパイラがマクロの variadic generic 型パラメータ (`each P`, `Instance`) を推論します。

## Usage

### インスタンスメソッド: `@Advise`

クロージャの引数に `instance` (`self` を受け取る) を先頭に、続けて関数パラメータを列挙します。

```swift
import SwiftAspectOrientedMacro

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

### static メソッド / free function: `@AdviseFunction`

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

### `around` -- リトライ

`proceed` クロージャが元のメソッド本体をラップしています。呼び出してそのまま実行、呼ばずにスキップ、複数回呼んでリトライが可能です。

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
        // ネットワーク呼び出し
    }
}
```

### `around` -- パフォーマンス計測

```swift
import Foundation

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

### `async` / `async throws` 関数

`before`, `afterReturning`, `afterThrowing`, `after` は async 関数にそのまま使えます。アドバイスクロージャ自体は同期のままです。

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

`around` では `proceed` クロージャが `async throws` になり、`await` が必要です。同じ `around:` ラベルを使い、コンパイラがクロージャの型からオーバーロードを自動選択します。

### ジェネリック関数

ジェネリック関数に対応しています。型パラメータ（例: `T`）はアトリビュートのスコープ外のため、アドバイスクロージャではジェネリック型のパラメータに `Any` を使います。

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

戻り値の型は保持されます -- `save(42)` は `Any` ではなく `Int` を返します。`around` アドバイスでは、展開後の本体内で `as! T` により元の型にキャストされます。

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
        // 非同期ネットワーク呼び出し
    }
}
```

## Advice 一覧

| Advice | クロージャシグネチャ | 実行タイミング |
|---|---|---|
| `before` | `(Instance, P...) -> Void` | 本体実行前 |
| `afterReturning` | `(Instance, P..., Any) -> Void` | 正常終了後 (`result` は `Any`) |
| `afterThrowing` | `(Instance, P..., any Error) -> Void` | throw 後 |
| `after` | `(Instance, P...) -> Void` | 正常/異常を問わず必ず (`defer` として展開) |
| `around` | `(Instance, P..., () throws -> Any) throws -> Any` | 本体をラップ (`proceed` で実行) |
| `around` (async) | `(Instance, P..., () async throws -> Any) async throws -> Any` | 同上、async 関数用 |

- `P...` は対象関数のパラメータ型に対応する variadic generics
- `Instance` は `self` の具体型 (instance methods のみ)
- `@AdviseFunction` は `Instance` パラメータなし
- 全クロージャ optional、少なくとも 1 つ必要
- クロージャの型注釈は **必須** (variadic generics の型推論に必要)

## 仕組み

`@Advise` は `BodyMacro` であり、コンパイル時に関数 body を **置換** します。例えば:

```swift
@Advise(before: { (instance: C, x: Int) in print(x) })
func f(_ x: Int) -> Int { return x * 2 }
```

マクロ展開後は概ね以下のようになります:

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

元の body は IIFE (Immediately Invoked Function Expression) -- 定義と呼び出しを一度に行うクロージャ (`{ ... }()`) -- でラップされます。これにより戻り値をキャプチャしつつ、`self` を暗黙的に参照できます。`around` では元の body をネスト関数 `__proceed()` に包んでアドバイスクロージャに渡します。`after` は `defer` ブロックとして展開されます。`throws` 関数で `afterThrowing` が指定されている場合は `do-catch` が生成されます。`async` 関数では IIFE の代わりにネスト async 関数でラップし、`__proceed()` も `async throws` になります。

## プロジェクト構成

```
Sources/
  SwiftAspectOrientedMacro/  -- 公開マクロ宣言 (@Advise, @AdviseFunction)
  SwiftAOPMacros/       -- BodyMacro 実装 (compiler plugin)
Examples/               -- 実行可能なサンプル (swift run SwiftAOPExamples)
Tests/
  SwiftAOPTests/        -- E2E テスト (Swift Testing)
  SwiftAOPMacrosTests/  -- マクロ展開 + 診断テスト (assertMacroExpansion)
```

## Limitations (v1)

- `inout` / 可変長パラメータは非対応
- 1 メソッドに 1 マクロ (Swift 言語の制約)
- `around` の `proceed` 戻り値と `afterReturning` の `result` は `Any` (型キャストが必要)

## サンプル実行

```bash
swift run SwiftAOPExamples
```

## テスト実行

```bash
# Xcode
xcodebuild test -scheme swift-aspect-oriented-macro
# または Cmd+U

# コマンドライン (Xcode が必要)
swift test
```

## License

MIT
