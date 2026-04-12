/// Retry example — automatically retry a flaky operation.
///
/// ```swift
/// let client = APIClient()
/// let response = try client.request("/users")
/// // On transient failure, retries up to 3 times before propagating the error.
/// ```

import Foundation
import SwiftAspectOrientedMacro

struct APIError: Error {
    let statusCode: Int
}

final class APIClient {
    @Advise(
        around: { (instance: APIClient, path: String, proceed: () throws -> Any) throws -> Any in
            let maxRetries = 3
            for attempt in 1...maxRetries {
                do {
                    return try proceed()
                } catch {
                    if attempt == maxRetries { throw error }
                    print("[RETRY] attempt \(attempt) failed: \(error), retrying...")
                }
            }
            fatalError("unreachable")
        }
    )
    func request(_ path: String) throws -> String {
        // simulate network call
        return "{ \"status\": \"ok\" }"
    }
}
