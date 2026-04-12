/// Async retry example — automatically retry a flaky async operation.
///
/// ```swift
/// let client = AsyncAPIClient()
/// let response = try await client.request("/users")
/// // On transient failure, retries up to 3 times before propagating the error.
/// ```

import Foundation
import SwiftAspectOrientedMacro

final class AsyncAPIClient: @unchecked Sendable {
    @Advise(
        around: {
            (instance: AsyncAPIClient, path: String, proceed: () async throws -> Any) async throws
                -> Any in
            let maxRetries = 3
            for attempt in 1...maxRetries {
                do {
                    return try await proceed()
                } catch {
                    if attempt == maxRetries { throw error }
                    print("[RETRY] attempt \(attempt) failed: \(error), retrying...")
                    try await Task.sleep(for: .milliseconds(100 * attempt))
                }
            }
            fatalError("unreachable")
        }
    )
    func request(_ path: String) async throws -> String {
        // simulate async network call
        try await Task.sleep(for: .milliseconds(50))
        return "{ \"status\": \"ok\" }"
    }
}
