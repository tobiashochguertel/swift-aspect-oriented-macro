import SwiftDiagnostics
import SwiftSyntax

enum AdviseDiagnostic: String, DiagnosticMessage {
    case notAFunction
    case missingBody
    case noAdvice
    case unsupportedDeclaration
    case unsupportedParameter
    case unsupportedGenerics
    case unsupportedAsync
    case explicitTypesRequired
    case instanceMacroOnStatic
    case functionMacroOnInstance

    var severity: DiagnosticSeverity { .error }

    var message: String {
        switch self {
        case .notAFunction:
            return "@Advise can only be attached to functions"
        case .missingBody:
            return "@Advise requires a function body"
        case .noAdvice:
            return
                "@Advise requires at least one advice closure (before / after / afterReturning / afterThrowing / around)"
        case .unsupportedDeclaration:
            return
                "@Advise does not support initializers, deinitializers, accessors, or subscripts in v1"
        case .unsupportedParameter:
            return "@Advise does not support inout or variadic parameters"
        case .unsupportedGenerics:
            return "@Advise does not support generic functions in v1"
        case .unsupportedAsync:
            return "@Advise does not support async functions in v1"
        case .explicitTypesRequired:
            return
                "Advise advice closures must have explicit parameter types for type inference, e.g. { (a: Int, b: Int, instance: Self) in ... }"
        case .instanceMacroOnStatic:
            return
                "@Advise cannot be attached to static/class methods or free functions. Use @AdviseFunction instead"
        case .functionMacroOnInstance:
            return "@AdviseFunction cannot be attached to instance methods. Use @Advise instead"
        }
    }

    var diagnosticID: MessageID {
        MessageID(domain: "SwiftAOPMacros", id: rawValue)
    }
}
