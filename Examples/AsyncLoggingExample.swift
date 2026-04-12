/// Async logging example — log entry, exit, and errors on async methods.
///
/// ```swift
/// let repo = AsyncUserRepository()
/// let user = try await repo.findUser(byID: 42)
/// // Prints:
/// //   [LOG] -> findUser(byID: 42)
/// //   [LOG] <- findUser(byID:) returned User(id: 42, name: "Alice")
/// ```

import Foundation
import SwiftAspectOrientedMacro

final class AsyncUserRepository: @unchecked Sendable {
    @Advise(
        before: { (instance: AsyncUserRepository, id: Int) in
            print("[LOG] -> findUser(byID: \(id))")
        },
        afterReturning: { (instance: AsyncUserRepository, id: Int, result: Any) in
            print("[LOG] <- findUser(byID:) returned \(result)")
        },
        afterThrowing: { (instance: AsyncUserRepository, id: Int, error: any Error) in
            print("[LOG] x findUser(byID:) threw \(error)")
        }
    )
    func findUser(byID id: Int) async throws -> User {
        // simulate async DB lookup
        try await Task.sleep(for: .milliseconds(50))
        guard id > 0 else {
            throw NSError(domain: "DB", code: 404)
        }
        return User(id: id, name: "Alice")
    }
}
