import SwiftCompilerPlugin
import SwiftSyntaxMacros

@main
struct SwiftAOPMacrosPlugin: CompilerPlugin {
    let providingMacros: [Macro.Type] = [
        AdviseMacro.self,
        AdviseFunctionMacro.self,
    ]
}
