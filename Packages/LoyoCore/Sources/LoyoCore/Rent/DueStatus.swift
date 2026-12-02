/// Statut d'une échéance, toujours recalculé (jamais stocké) à partir des paiements imputés.
public enum DueStatus: String, Sendable, CaseIterable, Codable {
    case upcoming
    case paid
    case partial
    case late
    case unpaid

    /// L'échéance appelle une action du bailleur (relance, suivi).
    public var needsAttention: Bool {
        switch self {
        case .late, .unpaid: true
        case .upcoming, .paid, .partial: false
        }
    }
}

public enum DueStatusResolver {
    /// Au-delà de ce délai après l'échéance, un retard devient un impayé.
    public static let defaultUnpaidThresholdDays = 30

    /// - Payé : montant réglé ≥ montant dû.
    /// - Impayé : déclaré comme tel, ou dû depuis plus de `unpaidAfterDays` jours.
    /// - En retard : échéance dépassée sans aucun paiement.
    /// - Partiel : paiement inférieur au montant dû (dépassé ou non).
    /// - À venir : échéance future, rien de payé.
    public static func status(
        total: Money,
        paid: Money,
        dueDate: LocalDate,
        today: LocalDate,
        declaredUnpaid: Bool = false,
        unpaidAfterDays: Int = defaultUnpaidThresholdDays
    ) -> DueStatus {
        if paid >= total { return .paid }
        if declaredUnpaid { return .unpaid }
        let daysLate = today.days(since: dueDate)
        if daysLate > unpaidAfterDays { return .unpaid }
        if paid.isPositive { return .partial }
        if daysLate > 0 { return .late }
        return .upcoming
    }
}
