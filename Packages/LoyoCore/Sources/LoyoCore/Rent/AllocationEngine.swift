/// Reste dû sur une échéance, dans l'ordre où elle doit être soldée.
public struct OpenBalance<ID: Hashable & Sendable>: Sendable, Hashable {
    public let id: ID
    public let remaining: Money

    public init(id: ID, remaining: Money) {
        self.id = id
        self.remaining = remaining
    }
}

public struct AllocationLine<ID: Hashable & Sendable>: Sendable, Hashable {
    public let id: ID
    public let amount: Money
}

public struct AllocationResult<ID: Hashable & Sendable>: Sendable, Hashable {
    public let lines: [AllocationLine<ID>]
    /// Trop-perçu non imputé (avance du locataire).
    public let unallocated: Money
}

/// Répartit un paiement sur les échéances ouvertes, de la plus ancienne à la plus récente.
public enum AllocationEngine {
    public static func allocate<ID>(_ amount: Money, to balances: [OpenBalance<ID>]) -> AllocationResult<ID> {
        var left = amount
        var lines: [AllocationLine<ID>] = []
        for balance in balances where left.isPositive && balance.remaining.isPositive {
            let part = min(left, balance.remaining)
            lines.append(AllocationLine(id: balance.id, amount: part))
            left -= part
        }
        return AllocationResult(lines: lines, unallocated: max(left, .zero))
    }
}
