import Foundation
import LoyoCore
import SwiftData

/// Bien loué. Un immeuble (`kind == .building`) peut contenir des lots, eux-mêmes des biens.
@Model
final class RentalProperty {
    var uuid: UUID = UUID()
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
    var isArchived: Bool = false
    var name: String = ""
    var kindRaw: String = PropertyKind.apartment.rawValue
    var street: String = ""
    var postalCode: String = ""
    var city: String = ""
    var surface: Double = 0
    var rooms: Int = 0
    var isFurnished: Bool = false
    var acquisitionDate: Date?
    var acquisitionPriceCents: Int = 0
    var notaryFeesCents: Int = 0
    var energyClassRaw: String?
    var energyDiagnosticDate: Date?
    /// Commune soumise à l'encadrement des loyers.
    var isRentControlled: Bool = false
    var notes: String = ""

    var owner: Landlord?
    var parent: RentalProperty?

    @Relationship(deleteRule: .nullify, inverse: \RentalProperty.parent)
    var lots: [RentalProperty]? = []

    @Relationship(deleteRule: .cascade, inverse: \Lease.property)
    var leases: [Lease]? = []

    @Relationship(deleteRule: .cascade, inverse: \Expense.property)
    var expenses: [Expense]? = []

    @Relationship(deleteRule: .cascade, inverse: \Loan.property)
    var loans: [Loan]? = []

    @Relationship(deleteRule: .cascade, inverse: \RentalDocument.property)
    var documents: [RentalDocument]? = []

    @Relationship(deleteRule: .cascade, inverse: \Intervention.property)
    var interventions: [Intervention]? = []

    @Relationship(deleteRule: .cascade, inverse: \Attachment.property)
    var photos: [Attachment]? = []

    init(name: String, kind: PropertyKind = .apartment) {
        self.name = name
        self.kindRaw = kind.rawValue
    }

    var kind: PropertyKind {
        get { PropertyKind(rawValue: kindRaw) ?? .apartment }
        set { kindRaw = newValue.rawValue }
    }

    var energyClass: EnergyClass? {
        get { energyClassRaw.flatMap(EnergyClass.init(rawValue:)) }
        set { energyClassRaw = newValue?.rawValue }
    }

    var acquisitionPrice: Money {
        get { Money(cents: acquisitionPriceCents) }
        set { acquisitionPriceCents = newValue.cents }
    }

    var notaryFees: Money {
        get { Money(cents: notaryFeesCents) }
        set { notaryFeesCents = newValue.cents }
    }

    /// « 12 rue des Tables Claudiennes, 69001 Lyon ».
    var fullAddress: String {
        let cityLine = [postalCode, city].filter { !$0.isEmpty }.joined(separator: " ")
        return [street, cityLine].filter { !$0.isEmpty }.joined(separator: ", ")
    }

    /// Bail en cours (actif ou en préavis) le plus récent.
    var currentLease: Lease? {
        (leases ?? [])
            .filter { $0.status != .ended }
            .max { $0.startDate < $1.startDate }
    }

    var isOccupied: Bool { currentLease != nil }
}

/// Prêt immobilier. Le tableau d'amortissement est calculé, jamais stocké.
@Model
final class Loan {
    var uuid: UUID = UUID()
    var createdAt: Date = Date()
    var bankName: String = ""
    var principalCents: Int = 0
    /// Taux annuel en points de base (`135` = 1,35 %).
    var rateBasisPoints: Int = 0
    var durationMonths: Int = 240
    var startDate: Date = Date()
    var monthlyPaymentCents: Int = 0
    var insuranceMonthlyCents: Int = 0
    var feesCents: Int = 0
    var notes: String = ""

    var property: RentalProperty?

    init(bankName: String, principal: Money, rateBasisPoints: Int, durationMonths: Int, startDate: Date) {
        self.bankName = bankName
        self.principalCents = principal.cents
        self.rateBasisPoints = rateBasisPoints
        self.durationMonths = durationMonths
        self.startDate = startDate
    }

    var principal: Money { Money(cents: principalCents) }
    var monthlyPayment: Money { Money(cents: monthlyPaymentCents) }
    var insuranceMonthly: Money { Money(cents: insuranceMonthlyCents) }

    /// Mensualité totale (échéance + assurance).
    var monthlyOutflow: Money { monthlyPayment + insuranceMonthly }

    func isRunning(on date: LocalDate, calendar: Calendar = .current) -> Bool {
        let start = LocalDate(startDate, calendar: calendar)
        let end = start.adding(months: durationMonths)
        return date >= start && date < end
    }
}

/// Dépense rattachée à un bien, catégorisée selon les lignes de la 2044.
@Model
final class Expense {
    var uuid: UUID = UUID()
    var createdAt: Date = Date()
    var label: String = ""
    var categoryRaw: String = ExpenseCategory.other.rawValue
    var amountCents: Int = 0
    var date: Date = Date()
    var supplier: String = ""
    var isRecoverable: Bool = false
    /// Année fiscale de rattachement (par défaut l'année de paiement).
    var taxYear: Int = 0
    var notes: String = ""

    var property: RentalProperty?
    var lease: Lease?
    var settlement: ChargeSettlement?
    var intervention: Intervention?

    @Relationship(deleteRule: .cascade, inverse: \Attachment.expense)
    var receipt: Attachment?

    init(label: String, category: ExpenseCategory, amount: Money, date: Date, calendar: Calendar = .current) {
        self.label = label
        self.categoryRaw = category.rawValue
        self.amountCents = amount.cents
        self.date = date
        self.isRecoverable = category.isRecoverableByDefault
        self.taxYear = calendar.component(.year, from: date)
    }

    var category: ExpenseCategory {
        get { ExpenseCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }

    var amount: Money {
        get { Money(cents: amountCents) }
        set { amountCents = newValue.cents }
    }
}

/// Intervention ou chantier sur un bien. Une fois terminée, elle peut générer une dépense.
@Model
final class Intervention {
    var uuid: UUID = UUID()
    var createdAt: Date = Date()
    var title: String = ""
    var details: String = ""
    var contractorName: String = ""
    var contractorPhone: String = ""
    var estimatedCostCents: Int = 0
    var actualCostCents: Int = 0
    var statusRaw: String = InterventionStatus.todo.rawValue
    var date: Date = Date()

    var property: RentalProperty?

    @Relationship(deleteRule: .nullify, inverse: \Expense.intervention)
    var expense: Expense?

    @Relationship(deleteRule: .cascade, inverse: \Attachment.intervention)
    var photos: [Attachment]? = []

    init(title: String, status: InterventionStatus = .todo) {
        self.title = title
        self.statusRaw = status.rawValue
    }

    var status: InterventionStatus {
        get { InterventionStatus(rawValue: statusRaw) ?? .todo }
        set { statusRaw = newValue.rawValue }
    }
}
