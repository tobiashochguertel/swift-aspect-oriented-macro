# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Todos

Task tracking lives in `project-todos.yaml`. Follow the project-todos instructions in
[AGENTS.md](AGENTS.md) when planning work, adding todos, or validating the tracker.

## Build & Test Commands

```bash
swift build                          # Build all targets
swift test --enable-swift-testing    # Run all tests (uses Swift Testing framework)
swift build --target SwiftAOPExamples  # Build examples
swift run SwiftAOPExamples           # Run examples
```

Run a single test by name:
```bash
swift test --enable-swift-testing --filter "TestName"
```

CI runs on macOS (macos-26) with the workflow at `.github/workflows/test.yml`.

## Architecture

This is a Swift Macro package implementing compile-time Aspect-Oriented Programming via SE-0415 `BodyMacro`. It uses variadic generics (SE-0393) for type-safe parameter forwarding.

### Targets

- **SwiftAspectOrientedMacro** (`Sources/SwiftAspectOrientedMacro/`) — Public API. Declares `@Advise` (instance methods) and `@AdviseFunction` (static/free functions) macros with multiple overloads for sync, throws, and async throws variants.
- **SwiftAOPMacros** (`Sources/SwiftAOPMacros/`) — Compiler plugin (the macro implementation). Key files:
  - `AdviseMacro.swift` — `AdviseMacro`/`AdviseFunctionMacro` types conforming to `BodyMacro`, plus `AdviseExpander` which does all code generation. The expander extracts advice bindings from the attribute arguments, analyzes the function via `FunctionDeclAnalyzer`, and builds the replacement body as raw source strings.
  - `FunctionDeclAnalyzer.swift` — Extracts function metadata (params, throws/async, return type, static) from `FunctionDeclSyntax`.
  - `Diagnostics.swift` — Custom diagnostic messages for invalid usage.
  - `Plugin.swift` — `CompilerPlugin` entry point registering both macros.

### Code Generation Strategy

`AdviseExpander.buildExpansionSource()` generates the replacement function body:
- `before`/`afterReturning`/`afterThrowing`/`after`/`around` closures are bound to `__before`, `__afterReturning`, etc.
- The original body is wrapped in an IIFE (sync), a nested `__body()` function (async), or a nested `__proceed()` function (around).
- `after` uses `defer`. `afterThrowing` wraps in `do-catch`. `around` passes `__proceed` to the advice closure.
- Instance mode (`@Advise`) prepends `self` to call arguments; function mode (`@AdviseFunction`) does not.

### Test Suites

- **SwiftAOPMacrosTests** — Macro expansion tests using `assertMacroExpansion` from SwiftSyntaxMacrosTestSupport. Tests the generated source code.
- **SwiftAOPTests** — End-to-end tests (Swift Testing `@Test`) verifying runtime behavior: `EndToEndTests.swift`, `AsyncEndToEndTests.swift`, `GenericEndToEndTests.swift`.

## Workflow Rules

- When adding features, changing APIs, or modifying behavior, update README.md (and README-ja.md if applicable) to reflect the changes.

## Key Constraints

- Swift 6.0+ with strict concurrency (swift-tools-version: 6.0)
- `inout` and variadic parameters are not supported
- Closure parameter types in advice must be written explicitly (compiler needs them for variadic generic inference)
- `around`'s `proceed` returns `Any`; generic return types use `as! T` cast in expanded code
