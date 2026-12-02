/// Moment d'exigibilité du loyer.
public enum PaymentTiming: String, Sendable, Codable, CaseIterable {
    /// « À échoir » : le loyer du mois est payable au début de la période (cas le plus courant).
    case inAdvance
    /// « À terme échu » : le loyer du mois est payable le mois suivant.
    case inArrears
}

/// Conditions financières d'un bail, réduites à ce qui sert au calcul des échéances.
public struct LeaseTerms: Sendable, Hashable {
    public var startDate: LocalDate
    /// Dernier jour d'occupation (inclus), ou `nil` si le bail court toujours.
    public var endDate: LocalDate?
    public var monthlyRent: Money
    public var monthlyCharges: Money
    /// Jour d'échéance dans le mois (1…31, ramené au dernier jour pour les mois courts).
    public var dueDay: Int
    public var timing: PaymentTiming

    public init(
        startDate: LocalDate,
        endDate: LocalDate? = nil,
        monthlyRent: Money,
        monthlyCharges: Money,
        dueDay: Int,
        timing: PaymentTiming = .inAdvance
    ) {
        self.startDate = startDate
        self.endDate = endDate
        self.monthlyRent = monthlyRent
        self.monthlyCharges = monthlyCharges
        self.dueDay = dueDay
        self.timing = timing
    }
}

/// Échéance calculée pour un mois donné.
public struct ScheduledDue: Sendable, Hashable {
    public let period: MonthPeriod
    /// Premier jour couvert par l'échéance (entrée du locataire en cours de mois incluse).
    public let coverageStart: LocalDate
    /// Dernier jour couvert (départ en cours de mois inclus).
    public let coverageEnd: LocalDate
    public let dueDate: LocalDate
    public let rent: Money
    public let charges: Money
    public let isProrated: Bool

    public var total: Money { rent + charges }
    public var occupiedDays: Int { coverageEnd.days(since: coverageStart) + 1 }
}

/// Génère les échéances mensuelles d'un bail, avec prorata au jour près
/// (jours occupés / jours réels du mois) pour le premier et le dernier mois.
public enum RentScheduleCalculator {
    /// Échéances du mois de début du bail jusqu'à `lastPeriod` inclus (ou jusqu'à la fin du bail).
    public static func schedule(for terms: LeaseTerms, through lastPeriod: MonthPeriod) -> [ScheduledDue] {
        var last = lastPeriod
        if let endDate = terms.endDate {
            guard endDate >= terms.startDate else { return [] }
            last = min(last, endDate.period)
        }
        return MonthPeriod.range(from: terms.startDate.period, through: last)
            .compactMap { due(for: $0, terms: terms) }
    }

    /// Échéance d'un mois précis, ou `nil` si le bail ne couvre aucun jour de ce mois.
    public static func due(for period: MonthPeriod, terms: LeaseTerms) -> ScheduledDue? {
        let coverageStart = max(period.firstDay, terms.startDate)
        let coverageEnd = terms.endDate.map { min(period.lastDay, $0) } ?? period.lastDay
        guard coverageEnd >= coverageStart else { return nil }

        let occupiedDays = coverageEnd.days(since: coverageStart) + 1
        let isProrated = occupiedDays < period.numberOfDays
        let rent = isProrated
            ? terms.monthlyRent.scaled(by: occupiedDays, over: period.numberOfDays)
            : terms.monthlyRent
        let charges = isProrated
            ? terms.monthlyCharges.scaled(by: occupiedDays, over: period.numberOfDays)
            : terms.monthlyCharges

        return ScheduledDue(
            period: period,
            coverageStart: coverageStart,
            coverageEnd: coverageEnd,
            dueDate: dueDate(for: period, coverageStart: coverageStart, terms: terms),
            rent: rent,
            charges: charges,
            isProrated: isProrated
        )
    }

    static func dueDate(for period: MonthPeriod, coverageStart: LocalDate, terms: LeaseTerms) -> LocalDate {
        switch terms.timing {
        case .inAdvance:
            let nominal = LocalDate(year: period.year, month: period.month, day: terms.dueDay)
            // Entrée après le jour d'échéance : le premier loyer est exigible à l'entrée.
            return max(nominal, coverageStart)
        case .inArrears:
            let next = period.next
            return LocalDate(year: next.year, month: next.month, day: terms.dueDay)
        }
    }
}
