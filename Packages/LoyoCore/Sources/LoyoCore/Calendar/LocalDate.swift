import Foundation

/// Date civile (jour, mois, année) sans heure ni fuseau horaire.
/// Tous les calculs de loyers se font sur ce type, ce qui évite les décalages
/// liés aux fuseaux et aux changements d'heure.
public struct LocalDate: Hashable, Comparable, Sendable, Codable {
    public let year: Int
    public let month: Int
    public let day: Int

    /// Les valeurs hors limites sont ramenées dans l'intervalle valide
    /// (mois 1…12, jour 1…dernier jour du mois) : `LocalDate(2026, 2, 31)` → 28/02/2026.
    public init(year: Int, month: Int, day: Int) {
        let clampedMonth = min(max(month, 1), 12)
        self.year = year
        self.month = clampedMonth
        self.day = min(max(day, 1), LocalDate.numberOfDays(year: year, month: clampedMonth))
    }

    /// Nombre de jours depuis le 01/01/1970.
    public init(ordinal: Int) {
        // Algorithme « civil_from_days » (H. Hinnant), valable pour tout le calendrier grégorien proleptique.
        let z = ordinal + 719_468
        let era = (z >= 0 ? z : z - 146_096) / 146_097
        let doe = z - era * 146_097
        let yoe = (doe - doe / 1_460 + doe / 36_524 - doe / 146_096) / 365
        let doy = doe - (365 * yoe + yoe / 4 - yoe / 100)
        let mp = (5 * doy + 2) / 153
        let d = doy - (153 * mp + 2) / 5 + 1
        let m = mp < 10 ? mp + 3 : mp - 9
        let y = yoe + era * 400 + (m <= 2 ? 1 : 0)
        self.init(year: y, month: m, day: d)
    }

    /// Nombre de jours depuis le 01/01/1970.
    public var ordinal: Int {
        let y = month <= 2 ? year - 1 : year
        let era = (y >= 0 ? y : y - 399) / 400
        let yoe = y - era * 400
        let mp = month > 2 ? month - 3 : month + 9
        let doy = (153 * mp + 2) / 5 + day - 1
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        return era * 146_097 + doe - 719_468
    }

    public static func isLeapYear(_ year: Int) -> Bool {
        (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
    }

    public static func numberOfDays(year: Int, month: Int) -> Int {
        switch month {
        case 2: isLeapYear(year) ? 29 : 28
        case 4, 6, 9, 11: 30
        default: 31
        }
    }

    public func adding(days: Int) -> LocalDate {
        LocalDate(ordinal: ordinal + days)
    }

    /// Ajoute des mois en ramenant le jour au dernier jour du mois si besoin (31/01 + 1 mois → 28/02).
    public func adding(months: Int) -> LocalDate {
        let target = MonthPeriod(year: year, month: month).adding(months: months)
        return LocalDate(year: target.year, month: target.month, day: day)
    }

    public func adding(years: Int) -> LocalDate {
        adding(months: years * 12)
    }

    /// Nombre de jours de `other` jusqu'à `self` (positif si `self` est postérieur).
    public func days(since other: LocalDate) -> Int {
        ordinal - other.ordinal
    }

    public var period: MonthPeriod { MonthPeriod(year: year, month: month) }

    public static func < (lhs: LocalDate, rhs: LocalDate) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }
}

extension LocalDate: CustomStringConvertible {
    /// `jj/mm/aaaa`.
    public var description: String { FrenchFormat.date(self) }
}

// MARK: - Conversion avec Foundation.Date

extension LocalDate {
    public init(_ date: Date, calendar: Calendar = .current) {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        self.init(year: components.year ?? 1970, month: components.month ?? 1, day: components.day ?? 1)
    }

    public static func today(calendar: Calendar = .current) -> LocalDate {
        LocalDate(Date(), calendar: calendar)
    }

    /// Date à midi heure locale (à l'abri des changements d'heure).
    public func date(calendar: Calendar = .current) -> Date {
        let components = DateComponents(year: year, month: month, day: day, hour: 12)
        return calendar.date(from: components) ?? Date(timeIntervalSince1970: TimeInterval(ordinal) * 86_400 + 43_200)
    }
}
