/// Logging example — print function entry, exit, and errors.
///
/// ```swift
/// let repo = UserRepository()
/// let user = try repo.findUser(byID: 42)
/// // Prints:
/// //   [LOG] → findUser(byID: 42)
/// //   [LOG] ← findUser(byID:) returned Optional(User(id: 42, name: "Alice"))
/// ```

import SwiftAspectOrientedMacro
import Foundation

struct User: Sendable {
    let id: Int
    let name: String
}

final class UserRepository {
    @Advise(
        before: { (id: Int, instance: UserRepository) in
            print("[LOG] → findUser(byID: \(id))")
        },
        afterReturning: { (id: Int, instance: UserRepository, result: Any) in
            print("[LOG] ← findUser(byID:) returned \(result)")
        },
        afterThrowing: { (id: Int, instance: UserRepository, error: any Error) in
            print("[LOG] ✗ findUser(byID:) threw \(error)")
        }
    )
    func findUser(byID id: Int) throws -> User? {
        // simulate DB lookup
        guard id > 0 else { throw NSError(domain: "DB", code: 404) }
        return User(id: id, name: "Alice")
    }
}
