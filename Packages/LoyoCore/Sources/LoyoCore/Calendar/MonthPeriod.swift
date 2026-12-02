/// Mois civil, identifié par une clé stable `"2026-12"` utilisée pour dédoublonner les échéances.
public struct MonthPeriod: Hashable, Comparable, Sendable, Codable {
    public let year: Int
    public let month: Int

    /// Normalise les mois hors intervalle : `MonthPeriod(year: 2026, month: 13)` → janvier 2027.
    public init(year: Int, month: Int) {
        let zeroBased = year * 12 + (month - 1)
        let normalizedYear = zeroBased >= 0 ? zeroBased / 12 : (zeroBased - 11) / 12
        self.year = normalizedYear
        self.month = zeroBased - normalizedYear * 12 + 1
    }

    public init(_ date: LocalDate) {
        self.init(year: date.year, month: date.month)
    }

    /// Lit une clé `"aaaa-mm"`.
    public init?(key: String) {
        let parts = key.split(separator: "-")
        guard parts.count == 2,
              let year = Int(parts[0]),
              let month = Int(parts[1]),
              (1...12).contains(month) else { return nil }
        self.init(year: year, month: month)
    }

    public var key: String {
        month < 10 ? "\(year)-0\(month)" : "\(year)-\(month)"
    }

    public var firstDay: LocalDate { LocalDate(year: year, month: month, day: 1) }
    public var lastDay: LocalDate { LocalDate(year: year, month: month, day: numberOfDays) }
    public var numberOfDays: Int { LocalDate.numberOfDays(year: year, month: month) }

    public func adding(months: Int) -> MonthPeriod {
        MonthPeriod(year: year, month: month + months)
    }

    public var next: MonthPeriod { adding(months: 1) }
    public var previous: MonthPeriod { adding(months: -1) }

    /// Nombre de mois de `other` jusqu'à `self`.
    public func months(since other: MonthPeriod) -> Int {
        (year * 12 + month) - (other.year * 12 + other.month)
    }

    public func contains(_ date: LocalDate) -> Bool {
        date.year == year && date.month == month
    }

    /// Tous les mois de `start` à `end` inclus (vide si `end` < `start`).
    public static func range(from start: MonthPeriod, through end: MonthPeriod) -> [MonthPeriod] {
        let count = end.months(since: start)
        guard count >= 0 else { return [] }
        return (0...count).map { start.adding(months: $0) }
    }

    public static func < (lhs: MonthPeriod, rhs: MonthPeriod) -> Bool {
        (lhs.year, lhs.month) < (rhs.year, rhs.month)
    }
}

extension MonthPeriod: CustomStringConvertible {
    /// « décembre 2026 ».
    public var description: String { FrenchFormat.month(self) }
}
