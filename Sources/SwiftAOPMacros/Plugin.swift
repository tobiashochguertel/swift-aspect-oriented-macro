import SwiftCompilerPlugin
import SwiftSyntaxMacros
import SwiftAOPMacroCore

@main
struct SwiftAOPMacrosPlugin: CompilerPlugin {
    let providingMacros: [Macro.Type] = [
        AdviseMacro.self,
        AdviseFunctionMacro.self,
    ]
}
