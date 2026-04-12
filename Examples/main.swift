import Foundation
import SwiftAspectOrientedMacro

// ================================================================
// SwiftAOP Examples Runner
// ================================================================

print("=== Logging Example ===\n")
do {
    let repo = UserRepository()
    let user = try repo.findUser(byID: 42)
    print("  Result: \(user as Any)")
    print()
    do {
        _ = try repo.findUser(byID: -1)
    } catch {
        print("  Caught expected error: \(error)\n")
    }
}

print("=== Retry Example ===\n")
do {
    let client = APIClient()
    let response = try client.request("/users")
    print("  Response: \(response)\n")
}

print("=== Static Function Example ===\n")
do {
    let result = MathUtils.factorial(5)
    print("  Result: \(result)\n")
}

print("=== Validation Example ===\n")
do {
    let svc = PaymentService()
    let receipt = svc.charge(amount: 99.99, currency: "USD")
    print("  Receipt: \(receipt)\n")
    // Uncomment to see validation failure:
    // _ = svc.charge(amount: -1, currency: "USD")
}

print("=== Performance Example ===\n")
do {
    let svc = DataService()
    // Use a small local file URL to avoid network dependency
    let tmpURL = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(
        "swiftaop_test.txt")
    try "hello".write(to: tmpURL, atomically: true, encoding: .utf8)
    let data = try svc.fetchData(from: tmpURL)
    print("  Fetched \(data.count) bytes\n")
    try FileManager.default.removeItem(at: tmpURL)
}

print("=== Async Logging Example ===\n")
do {
    let repo = AsyncUserRepository()
    let user = try await repo.findUser(byID: 42)
    print("  Result: \(user)")
    print()
    do {
        _ = try await repo.findUser(byID: -1)
    } catch {
        print("  Caught expected error: \(error)\n")
    }
}

print("=== Async Retry Example ===\n")
do {
    let client = AsyncAPIClient()
    let response = try await client.request("/users")
    print("  Response: \(response)\n")
}

print("All examples completed.")
