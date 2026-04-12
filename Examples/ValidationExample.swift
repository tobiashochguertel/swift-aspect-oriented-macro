/// Precondition validation example — reject invalid input before the body runs.
///
/// ```swift
/// let svc = PaymentService()
/// try svc.charge(amount: -100, currency: "USD")
/// // Throws: ValidationError before the body executes
/// ```

import Foundation
import SwiftAspectOrientedMacro

struct ValidationError: Error, CustomStringConvertible {
    let description: String
}

final class PaymentService {
    @Advise(
        before: { (amount: Double, currency: String, instance: PaymentService) in
            guard amount > 0 else {
                fatalError("amount must be positive, got \(amount)")
            }
            guard currency.count == 3 else {
                fatalError("currency must be a 3-letter code, got '\(currency)'")
            }
        }
    )
    func charge(amount: Double, currency: String) -> String {
        return "Charged \(amount) \(currency)"
    }
}
