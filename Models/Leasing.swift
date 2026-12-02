import Foundation
import LoyoCore
import SwiftData

/// Bail. Source des échéances mensuelles (`RentDue`), générées par `RentScheduleService`.
@Model
final class Lease {
    var uuid: UUID = UUID()
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
    var kindRaw: String = LeaseKind.unfurnished.rawValue
    var startDate: Date = Date()
    var durationMonths: Int = 36
    var rentCents: Int = 0
    var chargesCents: Int = 0
    var chargesModeRaw: String = ChargesMode.provision.rawValue
    var depositCents: Int = 0
    var dueDay: Int = 1
    var paymentTimingRaw: String = PaymentTiming.inAdvance.rawValue
    var paymentMethodRaw: String = PaymentMethod.transfer.rawValue
    /// Trimestre de l'IRL de référence, ex. « 2025-T2 ».
    var irlQuarterKey: String = ""
    /// Valeur de l'IRL de référence en centièmes (`14577` = 145,77).
    var irlValueHundredths: Int = 0
    /// Date de révision annuelle (par défaut la date anniversaire du bail).
    var revisionReferenceDate: Date?
    var statusRaw: String = LeaseStatus.active.rawValue
    var noticeDate: Date?
    /// Dernier jour d'occupation (inclus) une fois le départ connu.
    var endDate: Date?
    /// Encadrement des loyers : loyer de référence majoré et complément de loyer.
    var referenceRentCents: Int?
    var rentSupplementCents: Int?
    var notes: String = ""

    var property: RentalProperty?

    @Relationship(deleteRule: .nullify, inverse: \Tenant.leases)
    var tenants: [Tenant]? = []

    @Relationship(deleteRule: .nullify, inverse: \Guarantor.lease)
    var guarantors: [Guarantor]? = []

    @Relationship(deleteRule: .cascade, inverse: \RentDue.lease)
    var dues: [RentDue]? = []

    @Relationship(deleteRule: .cascade, inverse: \Payment.lease)
    var payments: [Payment]? = []

    @Relationship(deleteRule: .cascade, inverse: \RentRevision.lease)
    var revisions: [RentRevision]? = []

    @Relationship(deleteRule: .cascade, inverse: \ChargeSettlement.lease)
    var settlements: [ChargeSettlement]? = []

    @Relationship(deleteRule: .cascade, inverse: \Inspection.lease)
    var inspections: [Inspection]? = []

    @Relationship(deleteRule: .cascade, inverse: \InventoryItem.lease)
    var inventoryItems: [InventoryItem]? = []

    @Relationship(deleteRule: .nullify, inverse: \RentalDocument.lease)
    var documents: [RentalDocument]? = []

    @Relationship(deleteRule: .nullify, inverse: \Expense.lease)
    var expenses: [Expense]? = []

    init(kind: LeaseKind, startDate: Date, rent: Money, charges: Money, dueDay: Int) {
        self.kindRaw = kind.rawValue
        self.startDate = startDate
        self.rentCents = rent.cents
        self.chargesCents = charges.cents
        self.dueDay = dueDay
    }

    var kind: LeaseKind {
        get { LeaseKind(rawValue: kindRaw) ?? .unfurnished }
        set { kindRaw = newValue.rawValue }
    }

    var status: LeaseStatus {
        get { LeaseStatus(rawValue: statusRaw) ?? .active }
        set { statusRaw = newValue.rawValue }
    }

    var chargesMode: ChargesMode {
        get { ChargesMode(rawValue: chargesModeRaw) ?? .provision }
        set { chargesModeRaw = newValue.rawValue }
    }

    var paymentTiming: PaymentTiming {
        get { PaymentTiming(rawValue: paymentTimingRaw) ?? .inAdvance }
        set { paymentTimingRaw = newValue.rawValue }
    }

    var paymentMethod: PaymentMethod {
        get { PaymentMethod(rawValue: paymentMethodRaw) ?? .transfer }
        set { paymentMethodRaw = newValue.rawValue }
    }

    var rent: Money {
        get { Money(cents: rentCents) }
        set { rentCents = newValue.cents }
    }

    var charges: Money {
        get { Money(cents: chargesCents) }
        set { chargesCents = newValue.cents }
    }

    var deposit: Money {
        get { Money(cents: depositCents) }
        set { depositCents = newValue.cents }
    }

    var monthlyTotal: Money { rent + charges }

    /// « Léa Bernard » ou « Léa Bernard, Hugo Petit » en colocation.
    var tenantNames: String {
        let names = (tenants ?? []).map(\.fullName).sorted()
        return names.isEmpty ? String(localized: "Sans locataire") : names.joined(separator: ", ")
    }

    /// Conditions utilisées par le calcul des échéances.
    func terms(calendar: Calendar = .current) -> LeaseTerms {
        LeaseTerms(
            startDate: LocalDate(startDate, calendar: calendar),
            endDate: endDate.map { LocalDate($0, calendar: calendar) },
            monthlyRent: rent,
            monthlyCharges: charges,
            dueDay: dueDay,
            timing: paymentTiming
        )
    }
}

/// Échéance mensuelle d'un bail. Son statut est calculé à partir des imputations.
@Model
final class RentDue {
    var uuid: UUID = UUID()
    var createdAt: Date = Date()
    /// Clé de dédoublonnage « aaaa-mm » (pas de contrainte unique possible avec CloudKit).
    var periodKey: String = ""
    var periodStart: Date = Date()
    var periodEnd: Date = Date()
    var dueDate: Date = Date()
    var rentCents: Int = 0
    var chargesCents: Int = 0
    var isProrated: Bool = false
    var isDeclaredUnpaid: Bool = false
    var receiptNumber: String?
    var note: String = ""

    var lease: Lease?

    @Relationship(deleteRule: .cascade, inverse: \Allocation.due)
    var allocations: [Allocation]? = []

    @Relationship(deleteRule: .cascade, inverse: \Reminder.due)
    var reminders: [Reminder]? = []

    init(
        periodKey: String,
        periodStart: Date,
        periodEnd: Date,
        dueDate: Date,
        rent: Money,
        charges: Money,
        isProrated: Bool
    ) {
        self.periodKey = periodKey
        self.periodStart = periodStart
        self.periodEnd = periodEnd
        self.dueDate = dueDate
        self.rentCents = rent.cents
        self.chargesCents = charges.cents
        self.isProrated = isProrated
    }

    convenience init(scheduled: ScheduledDue, calendar: Calendar = .current) {
        self.init(
            periodKey: scheduled.period.key,
            periodStart: scheduled.coverageStart.date(calendar: calendar),
            periodEnd: scheduled.coverageEnd.date(calendar: calendar),
            dueDate: scheduled.dueDate.date(calendar: calendar),
            rent: scheduled.rent,
            charges: scheduled.charges,
            isProrated: scheduled.isProrated
        )
    }

    var rent: Money { Money(cents: rentCents) }
    var charges: Money { Money(cents: chargesCents) }
    var totalDue: Money { rent + charges }
    var paidAmount: Money { (allocations ?? []).map(\.amount).sum() }
    var remaining: Money { max(totalDue - paidAmount, .zero) }
    var period: MonthPeriod? { MonthPeriod(key: periodKey) }

    func status(today: LocalDate, calendar: Calendar = .current) -> DueStatus {
        DueStatusResolver.status(
            total: totalDue,
            paid: paidAmount,
            dueDate: LocalDate(dueDate, calendar: calendar),
            today: today,
            declaredUnpaid: isDeclaredUnpaid
        )
    }

    /// Date du dernier paiement imputé.
    var lastPaymentDate: Date? {
        (allocations ?? []).compactMap { $0.payment?.date }.max()
    }
}

/// Paiement reçu. Il est réparti sur une ou plusieurs échéances via des `Allocation`.
@Model
final class Payment {
    var uuid: UUID = UUID()
    var createdAt: Date = Date()
    var amountCents: Int = 0
    var date: Date = Date()
    var methodRaw: String = PaymentMethod.transfer.rawValue
    var payerName: String = ""
    var note: String = ""

    var lease: Lease?

    @Relationship(deleteRule: .cascade, inverse: \Allocation.payment)
    var allocations: [Allocation]? = []

    init(amount: Money, date: Date, method: PaymentMethod) {
        self.amountCents = amount.cents
        self.date = date
        self.methodRaw = method.rawValue
    }

    var amount: Money {
        get { Money(cents: amountCents) }
        set { amountCents = newValue.cents }
    }

    var method: PaymentMethod {
        get { PaymentMethod(rawValue: methodRaw) ?? .other }
        set { methodRaw = newValue.rawValue }
    }

    var allocatedAmount: Money { (allocations ?? []).map(\.amount).sum() }
    var unallocatedAmount: Money { max(amount - allocatedAmount, .zero) }
}

/// Part d'un paiement imputée sur une échéance.
@Model
final class Allocation {
    var uuid: UUID = UUID()
    var createdAt: Date = Date()
    var amountCents: Int = 0

    var payment: Payment?
    var due: RentDue?

    init(amount: Money) {
        self.amountCents = amount.cents
    }

    var amount: Money { Money(cents: amountCents) }
}

/// Historique des révisions annuelles de loyer (IRL).
@Model
final class RentRevision {
    var uuid: UUID = UUID()
    var createdAt: Date = Date()
    var effectiveDate: Date = Date()
    var oldRentCents: Int = 0
    var newRentCents: Int = 0
    var oldIRLKey: String = ""
    var oldIRLValueHundredths: Int = 0
    var newIRLKey: String = ""
    var newIRLValueHundredths: Int = 0
    var statusRaw: String = RevisionStatus.proposed.rawValue
    var wasFrozenByEnergyClass: Bool = false

    var lease: Lease?

    init(effectiveDate: Date, oldRent: Money, newRent: Money) {
        self.effectiveDate = effectiveDate
        self.oldRentCents = oldRent.cents
        self.newRentCents = newRent.cents
    }

    var status: RevisionStatus {
        get { RevisionStatus(rawValue: statusRaw) ?? .proposed }
        set { statusRaw = newValue.rawValue }
    }
}

/// Régularisation annuelle des charges (provisions perçues vs charges réelles récupérables).
@Model
final class ChargeSettlement {
    var uuid: UUID = UUID()
    var createdAt: Date = Date()
    var periodStart: Date = Date()
    var periodEnd: Date = Date()
    var provisionsCents: Int = 0
    var actualChargesCents: Int = 0
    /// Solde figé à la validation : positif = dû par le locataire, négatif = à rembourser.
    var balanceCents: Int = 0
    var statusRaw: String = SettlementStatus.draft.rawValue
    var validatedAt: Date?

    var lease: Lease?

    @Relationship(deleteRule: .nullify, inverse: \Expense.settlement)
    var expenses: [Expense]? = []

    init(periodStart: Date, periodEnd: Date) {
        self.periodStart = periodStart
        self.periodEnd = periodEnd
    }

    var status: SettlementStatus {
        get { SettlementStatus(rawValue: statusRaw) ?? .draft }
        set { statusRaw = newValue.rawValue }
    }
}

/// Relance envoyée pour une échéance impayée.
@Model
final class Reminder {
    var uuid: UUID = UUID()
    var createdAt: Date = Date()
    var levelRaw: String = ReminderLevel.friendly.rawValue
    var date: Date = Date()
    var sentToGuarantor: Bool = false
    var amountClaimedCents: Int = 0

    var due: RentDue?

    init(level: ReminderLevel, date: Date, amountClaimed: Money) {
        self.levelRaw = level.rawValue
        self.date = date
        self.amountClaimedCents = amountClaimed.cents
    }

    var level: ReminderLevel {
        get { ReminderLevel(rawValue: levelRaw) ?? .friendly }
        set { levelRaw = newValue.rawValue }
    }
}
