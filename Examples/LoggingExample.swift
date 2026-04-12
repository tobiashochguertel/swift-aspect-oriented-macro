/// Logging example — print function entry, exit, and errors.
///
/// ```swift
/// let repo = UserRepository()
/// let user = try repo.findUser(byID: 42)
/// // Prints:
/// //   [LOG] → findUser(byID: 42)
/// //   [LOG] ← findUser(byID:) returned Optional(User(id: 42, name: "Alice"))
/// ```

import Foundation
import SwiftAspectOrientedMacro

struct User: Sendable {
    let id: Int
    let name: String
}

final class UserRepository {
    @Advise(
        before: { (instance: UserRepository, id: Int) in
            print("[LOG] → findUser(byID: \(id))")
        },
        afterReturning: { (instance: UserRepository, id: Int, result: Any) in
            print("[LOG] ← findUser(byID:) returned \(result)")
        },
        afterThrowing: { (instance: UserRepository, id: Int, error: any Error) in
            print("[LOG] ✗ findUser(byID:) threw \(error)")
        }
    )
    func findUser(byID id: Int) throws -> User? {
        // simulate DB lookup
        guard id > 0 else { throw NSError(domain: "DB", code: 404) }
        return User(id: id, name: "Alice")
    }
}
