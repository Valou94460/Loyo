/// Arrondis entiers utilisés pour tous les calculs monétaires.
public enum Rounding {
    /// Division entière arrondie « au plus proche, demi s'éloignant de zéro »
    /// (arrondi commercial : 0,5 centime → 1 centime).
    ///
    /// Retourne 0 si `denominator` vaut 0 (cas invalide signalé en Debug).
    public static func divideHalfAwayFromZero(_ numerator: Int, by denominator: Int) -> Int {
        guard denominator != 0 else {
            assertionFailure("Division par zéro dans un calcul monétaire")
            return 0
        }
        let quotient = numerator / denominator
        let remainder = numerator % denominator
        guard remainder != 0 else { return quotient }
        if 2 * remainder.magnitude >= denominator.magnitude {
            let resultIsNegative = (numerator < 0) != (denominator < 0)
            return quotient + (resultIsNegative ? -1 : 1)
        }
        return quotient
    }
}
