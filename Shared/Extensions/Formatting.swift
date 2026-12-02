import Foundation
import LoyoCore

extension Money {
    /// `1 234,56 €`.
    var formatted: String { FrenchFormat.amount(self) }
    /// `1 235 €` (tableaux de bord, graphiques).
    var formattedRounded: String { FrenchFormat.amount(self, showsCents: false) }
    /// Valeur en euros pour Swift Charts.
    var euros: Double { Double(cents) / 100 }
}

extension Date {
    var localDate: LocalDate { LocalDate(self) }
    /// `jj/mm/aaaa`.
    var frenchShort: String { FrenchFormat.date(localDate) }
    /// « 5 décembre 2026 ».
    var frenchLong: String { FrenchFormat.longDate(localDate) }
}

extension MonthPeriod {
    /// « Décembre 2026 » (majuscule initiale pour les titres).
    var title: String {
        let label = FrenchFormat.month(self)
        return label.prefix(1).uppercased() + label.dropFirst()
    }

    /// « déc. » pour les axes de graphiques.
    var shortMonth: String {
        let names = ["janv.", "févr.", "mars", "avr.", "mai", "juin", "juil.", "août", "sept.", "oct.", "nov.", "déc."]
        return names[month - 1]
    }
}
