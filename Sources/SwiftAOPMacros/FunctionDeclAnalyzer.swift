import SwiftSyntax

/// Result of analyzing a function declaration for macro expansion.
struct FunctionDeclInfo {
    /// The internal parameter names, in declaration order.
    let parameterNames: [TokenSyntax]
    /// Whether the function is marked `throws`.
    let isThrowing: Bool
    /// Whether the function is marked `async`.
    let isAsync: Bool
    /// Whether the function is `static` or `class` (i.e., type-level).
    let isStatic: Bool
    /// The return type as it appears in source, or `Void` if omitted.
    let returnTypeDescription: String
    /// Whether the return type is `Void` (or omitted, which is equivalent).
    let isVoid: Bool
    /// Whether the function itself has generic parameters.
    let hasGenerics: Bool
    /// Whether any parameter is `inout` or variadic.
    let hasUnsupportedParameter: Bool
}

enum FunctionDeclAnalyzer {
    static func analyze(_ decl: FunctionDeclSyntax) -> FunctionDeclInfo {
        let signature = decl.signature
        let params = signature.parameterClause.parameters

        let parameterNames: [TokenSyntax] = params.map { param in
            // Use the second name if present (internal name), else the first.
            if let second = param.secondName {
                return second
            }
            return param.firstName
        }

        let effects = signature.effectSpecifiers
        let isThrowing = effects?.throwsClause != nil
        let isAsync = effects?.asyncSpecifier != nil

        let isStatic = decl.modifiers.contains { modifier in
            let kind = modifier.name.tokenKind
            return kind == .keyword(.static) || kind == .keyword(.class)
        }

        let returnType = signature.returnClause?.type
        let returnTypeDescription: String
        let isVoid: Bool
        if let returnType {
            let trimmed = returnType.trimmedDescription
            returnTypeDescription = trimmed
            isVoid = (trimmed == "Void" || trimmed == "()")
        } else {
            returnTypeDescription = "Void"
            isVoid = true
        }

        let hasGenerics = decl.genericParameterClause != nil

        let hasUnsupportedParameter = params.contains { param in
            // inout or variadic parameters are not supported.
            if param.type.is(AttributedTypeSyntax.self) {
                if let attributed = param.type.as(AttributedTypeSyntax.self) {
                    for spec in attributed.specifiers {
                        if let simple = spec.as(SimpleTypeSpecifierSyntax.self),
                            simple.specifier.tokenKind == .keyword(.inout)
                        {
                            return true
                        }
                    }
                }
            }
            if param.ellipsis != nil {
                return true
            }
            return false
        }

        return FunctionDeclInfo(
            parameterNames: parameterNames,
            isThrowing: isThrowing,
            isAsync: isAsync,
            isStatic: isStatic,
            returnTypeDescription: returnTypeDescription,
            isVoid: isVoid,
            hasGenerics: hasGenerics,
            hasUnsupportedParameter: hasUnsupportedParameter
        )
    }
}
