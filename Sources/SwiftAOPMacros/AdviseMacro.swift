import SwiftDiagnostics
import SwiftSyntax
import SwiftSyntaxMacros

public struct AdviseMacro: BodyMacro {
    public static func expansion(
        of node: AttributeSyntax,
        providingBodyFor declaration: some DeclSyntaxProtocol & WithOptionalCodeBlockSyntax,
        in context: some MacroExpansionContext
    ) throws -> [CodeBlockItemSyntax] {
        try AdviseExpander.expand(
            of: node,
            providingBodyFor: declaration,
            in: context,
            mode: .instance
        )
    }
}

public struct AdviseFunctionMacro: BodyMacro {
    public static func expansion(
        of node: AttributeSyntax,
        providingBodyFor declaration: some DeclSyntaxProtocol & WithOptionalCodeBlockSyntax,
        in context: some MacroExpansionContext
    ) throws -> [CodeBlockItemSyntax] {
        try AdviseExpander.expand(
            of: node,
            providingBodyFor: declaration,
            in: context,
            mode: .function
        )
    }
}

enum ExpansionMode {
    case instance
    case function
}

struct AdviceBindings {
    var before: ExprSyntax?
    var afterReturning: ExprSyntax?
    var afterThrowing: ExprSyntax?
    var after: ExprSyntax?
    var around: ExprSyntax?
}

enum AdviseExpander {
    // MARK: - Entry point

    static func expand(
        of node: AttributeSyntax,
        providingBodyFor declaration: some DeclSyntaxProtocol & WithOptionalCodeBlockSyntax,
        in context: some MacroExpansionContext,
        mode: ExpansionMode
    ) throws -> [CodeBlockItemSyntax] {
        guard let funcDecl = declaration.as(FunctionDeclSyntax.self) else {
            context.diagnose(
                Diagnostic(node: Syntax(node), message: AdviseDiagnostic.notAFunction)
            )
            return []
        }

        guard let body = funcDecl.body else {
            context.diagnose(
                Diagnostic(node: Syntax(node), message: AdviseDiagnostic.missingBody)
            )
            return []
        }

        let info = FunctionDeclAnalyzer.analyze(funcDecl)

        if info.hasGenerics {
            context.diagnose(
                Diagnostic(node: Syntax(node), message: AdviseDiagnostic.unsupportedGenerics))
            return []
        }
        if info.hasUnsupportedParameter {
            context.diagnose(
                Diagnostic(node: Syntax(node), message: AdviseDiagnostic.unsupportedParameter))
            return []
        }

        if mode == .instance && info.isStatic {
            context.diagnose(
                Diagnostic(node: Syntax(node), message: AdviseDiagnostic.instanceMacroOnStatic))
            return []
        }

        let advice = extractAdvice(from: node)

        let source = buildExpansionSource(info: info, body: body, advice: advice, mode: mode)
        let items: CodeBlockItemListSyntax = "\(raw: source)"
        return Array(items)
    }

    // MARK: - Extract advice

    private static func extractAdvice(from node: AttributeSyntax) -> AdviceBindings {
        var bindings = AdviceBindings()
        guard case let .argumentList(argList) = node.arguments else {
            return bindings
        }
        for arg in argList {
            guard let label = arg.label?.text else { continue }
            switch label {
            case "before": bindings.before = arg.expression
            case "afterReturning": bindings.afterReturning = arg.expression
            case "afterThrowing": bindings.afterThrowing = arg.expression
            case "after": bindings.after = arg.expression
            case "around": bindings.around = arg.expression
            default: break
            }
        }
        return bindings
    }

    // MARK: - Build expansion source

    static func buildExpansionSource(
        info: FunctionDeclInfo,
        body: CodeBlockSyntax,
        advice: AdviceBindings,
        mode: ExpansionMode
    ) -> String {
        var lines: [String] = []

        // --- 1. Bind advice closures. ---
        if let expr = advice.before {
            lines.append("let __before = \(expr.description)")
        }
        if let expr = advice.afterReturning {
            lines.append("let __afterReturning = \(expr.description)")
        }
        if let expr = advice.afterThrowing {
            lines.append("let __afterThrowing = \(expr.description)")
        }
        if let expr = advice.after {
            lines.append("let __after = \(expr.description)")
        }
        if let expr = advice.around {
            lines.append("let __around = \(expr.description)")
        }

        // --- 2. Build call argument strings. ---
        let paramNames = info.parameterNames.map(\.text)
        var callArgsList = paramNames
        if mode == .instance {
            callArgsList.insert("self", at: 0)
        }
        let callArgs = callArgsList.joined(separator: ", ")

        let bodyStatements = body.statements.description
        let returnType = info.returnTypeDescription

        // --- 3. Use `defer` for `after` so it always runs. ---
        if advice.after != nil {
            lines.append("defer { __after(\(callArgs)) }")
        }

        // --- 4. Determine do-catch need. ---
        // Only needed when afterThrowing is specified AND function is throwing.
        let needsCatch = info.isThrowing && advice.afterThrowing != nil

        // --- 5. Build core statements (success path). ---
        var core: [String] = []

        // before
        if advice.before != nil {
            core.append("__before(\(callArgs))")
        }

        // body invocation
        if advice.around != nil {
            // Wrap original body in a nested function so it captures `self`
            // implicitly (avoids [self] capture list type-inference issues).
            let asyncModifier = info.isAsync ? "async " : ""
            core.append("func __proceed() \(asyncModifier)throws -> Any {")
            core.append(bodyStatements)
            core.append("}")
            let tryExpr = info.isThrowing ? "try" : "try!"
            let awaitExpr = info.isAsync ? " await" : ""
            if info.isVoid {
                core.append(
                    "_ = \(tryExpr)\(awaitExpr) __around(\(argsWithTrailing(callArgs, "__proceed")))"
                )
            } else {
                core.append(
                    "let __rawResult = \(tryExpr)\(awaitExpr) __around(\(argsWithTrailing(callArgs, "__proceed")))"
                )
                core.append("let __result = __rawResult as! \(returnType)")
            }
        } else if info.isAsync {
            // For async functions, use a nested async function instead of IIFE.
            let throwsModifier = info.isThrowing ? " throws" : ""
            let maybeTry = info.isThrowing ? "try " : ""
            if info.isVoid {
                core.append("func __body() async\(throwsModifier) {")
                core.append(bodyStatements)
                core.append("}")
                core.append("\(maybeTry)await __body()")
            } else {
                core.append("func __body() async\(throwsModifier) -> \(returnType) {")
                core.append(bodyStatements)
                core.append("}")
                core.append("let __result: \(returnType) = \(maybeTry)await __body()")
            }
        } else {
            // Execute body via IIFE. The closure is immediately invoked (non-escaping),
            // so implicit self is allowed — no capture list needed.
            let maybeTry = info.isThrowing ? "try " : ""
            if info.isVoid {
                core.append("\(maybeTry)({")
                core.append(bodyStatements)
                core.append("})()")
            } else {
                core.append("let __result: \(returnType) = \(maybeTry){")
                core.append(bodyStatements)
                core.append("}()")
            }
        }

        // afterReturning
        if advice.afterReturning != nil {
            if info.isVoid {
                core.append("__afterReturning(\(argsWithTrailing(callArgs, "() as Any")))")
            } else {
                core.append("__afterReturning(\(argsWithTrailing(callArgs, "__result as Any")))")
            }
        }

        // return
        if !info.isVoid {
            core.append("return __result")
        }

        // --- 6. Assemble with do-catch if needed. ---
        if needsCatch {
            lines.append("do {")
            lines.append(contentsOf: core)
            lines.append("} catch {")
            lines.append("__afterThrowing(\(argsWithTrailing(callArgs, "error")))")
            lines.append("throw error")
            lines.append("}")
        } else {
            lines.append(contentsOf: core)
        }

        return lines.joined(separator: "\n")
    }

    private static func argsWithTrailing(_ callArgs: String, _ trailing: String) -> String {
        if callArgs.isEmpty {
            return trailing
        }
        return "\(callArgs), \(trailing)"
    }
}
