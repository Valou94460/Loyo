/// Montant en euros, stocké en centimes entiers pour éviter toute erreur d'arrondi.
public struct Money: Hashable, Comparable, Sendable, Codable {
    public var cents: Int

    public init(cents: Int) {
        self.cents = cents
    }

    /// `Money(euros: 1234, cents: 56)` → 1 234,56 €. Pour un montant négatif, passer `euros` négatif.
    public init(euros: Int, cents: Int = 0) {
        self.cents = euros * 100 + (euros < 0 ? -cents : cents)
    }

    public static let zero = Money(cents: 0)

    public var isZero: Bool { cents == 0 }
    public var isPositive: Bool { cents > 0 }
    public var isNegative: Bool { cents < 0 }
    public var magnitude: Money { Money(cents: abs(cents)) }

    /// Montant × numérateur / dénominateur, arrondi au centime (demi s'éloignant de zéro).
    /// Exemple : prorata `rent.scaled(by: 17, over: 31)`, révision `rent.scaled(by: newIRL, over: oldIRL)`.
    public func scaled(by numerator: Int, over denominator: Int) -> Money {
        Money(cents: Rounding.divideHalfAwayFromZero(cents * numerator, by: denominator))
    }

    public static func < (lhs: Money, rhs: Money) -> Bool { lhs.cents < rhs.cents }
    public static func + (lhs: Money, rhs: Money) -> Money { Money(cents: lhs.cents + rhs.cents) }
    public static func - (lhs: Money, rhs: Money) -> Money { Money(cents: lhs.cents - rhs.cents) }
    public static prefix func - (value: Money) -> Money { Money(cents: -value.cents) }
    public static func * (lhs: Money, rhs: Int) -> Money { Money(cents: lhs.cents * rhs) }
    public static func += (lhs: inout Money, rhs: Money) { lhs.cents += rhs.cents }
    public static func -= (lhs: inout Money, rhs: Money) { lhs.cents -= rhs.cents }
}

extension Money: CustomStringConvertible {
    /// Format français : `1 234,56 €`.
    public var description: String { FrenchFormat.amount(self) }
}

extension Sequence where Element == Money {
    public func sum() -> Money {
        reduce(.zero, +)
    }
}

extension Money {
    /// Lit une saisie utilisateur en français : « 1 234,56 », « 1234.5 », « 780 € ».
    /// Retourne `nil` si la saisie n'est pas un montant valide (plus de 2 décimales, lettres…).
    public init?(parsing input: String) {
        var text = input.filter { !$0.isWhitespace && $0 != "€" }
        var isNegative = false
        if let first = text.first, first == "-" || first == "\u{2212}" {
            isNegative = true
            text.removeFirst()
        }
        guard !text.isEmpty else { return nil }
        text = text.replacingOccurrences(of: ",", with: ".")
        let parts = text.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count <= 2 else { return nil }
        let integerPart = parts[0]
        let fractionPart = parts.count == 2 ? parts[1] : ""
        guard !(integerPart.isEmpty && fractionPart.isEmpty),
              integerPart.allSatisfy(\.isASCIIDigit),
              fractionPart.allSatisfy(\.isASCIIDigit),
              fractionPart.count <= 2,
              integerPart.count <= 12 else { return nil }
        let euros = Int(integerPart) ?? 0
        let paddedFraction = fractionPart.padding(toLength: 2, withPad: "0", startingAt: 0)
        let cents = Int(paddedFraction) ?? 0
        let total = euros * 100 + cents
        self.init(cents: isNegative ? -total : total)
    }
}

private extension Character {
    var isASCIIDigit: Bool { ("0"..."9").contains(self) }
}
