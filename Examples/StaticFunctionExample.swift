/// Static / free function example using @AdviseFunction.
///
/// ```swift
/// let result = MathUtils.factorial(5)
/// // Prints:
/// //   [TRACE] factorial(5) = 120
/// ```

import SwiftAspectOrientedMacro

enum MathUtils {
    @AdviseFunction(
        afterReturning: { (n: Int, result: Any) in
            print("[TRACE] factorial(\(n)) = \(result)")
        }
    )
    static func factorial(_ n: Int) -> Int {
        (1...max(1, n)).reduce(1, *)
    }
}
