/// Performance measurement example — time function execution.
///
/// ```swift
/// let svc = DataService()
/// let data = try svc.fetchData(from: url)
/// // Prints:
/// //   [PERF] fetchData(from:) took 0.523s
/// ```

import SwiftAspectOrientedMacro
import Foundation

final class DataService {
    @Advise(
        around: { (url: URL, instance: DataService, proceed: () throws -> Any) throws -> Any in
            let start = CFAbsoluteTimeGetCurrent()
            defer {
                let elapsed = CFAbsoluteTimeGetCurrent() - start
                print("[PERF] fetchData(from:) took \(String(format: "%.3f", elapsed))s")
            }
            return try proceed()
        }
    )
    func fetchData(from url: URL) throws -> Data {
        try Data(contentsOf: url)
    }
}
