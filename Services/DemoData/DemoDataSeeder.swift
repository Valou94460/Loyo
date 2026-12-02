#if DEBUG
import Foundation
import LoyoCore
import SwiftData

/// Données de démonstration (Debug uniquement) : 2 biens, 2 locataires, environ 12 mois d'historique.
/// Elles vivent dans une base locale séparée (`LoyoDemo`), jamais synchronisée avec iCloud.
@MainActor
enum DemoDataSeeder {
    static func seedIfEmpty(in context: ModelContext, today: LocalDate = .today(), calendar: Calendar = .current) throws {
        guard try context.fetchCount(FetchDescriptor<RentalProperty>()) == 0 else { return }
        try seed(in: context, today: today, calendar: calendar)
    }

    static func reset(in context: ModelContext, today: LocalDate = .today(), calendar: Calendar = .current) throws {
        for model in LoyoSchemaV1.models {
            try deleteAll(model, in: context)
        }
        try context.save()
        try seed(in: context, today: today, calendar: calendar)
    }

    static func seed(in context: ModelContext, today: LocalDate, calendar: Calendar) throws {
        func date(_ day: LocalDate) -> Date { day.date(calendar: calendar) }
        let thisMonth = today.period

        // Bailleur
        let landlord = Landlord(displayName: "Camille Martin")
        landlord.street = "8 quai Saint-Vincent"
        landlord.postalCode = "69001"
        landlord.city = "Lyon"
        landlord.email = "camille.martin@example.com"
        landlord.phone = "06 12 34 56 78"
        context.insert(landlord)

        // Biens
        let flat = RentalProperty(name: "T2 Croix-Rousse", kind: .apartment)
        flat.street = "14 rue d'Austerlitz"
        flat.postalCode = "69004"
        flat.city = "Lyon"
        flat.surface = 42
        flat.rooms = 2
        flat.acquisitionDate = date(LocalDate(year: 2019, month: 6, day: 14))
        flat.acquisitionPrice = Money(euros: 189_000)
        flat.notaryFees = Money(euros: 14_200)
        flat.energyClass = .c
        flat.energyDiagnosticDate = date(LocalDate(year: 2019, month: 5, day: 2))
        flat.isRentControlled = true

        let studio = RentalProperty(name: "Studio Part-Dieu", kind: .apartment)
        studio.street = "61 rue de Bonnel"
        studio.postalCode = "69003"
        studio.city = "Lyon"
        studio.surface = 24
        studio.rooms = 1
        studio.isFurnished = true
        studio.acquisitionDate = date(LocalDate(year: 2021, month: 9, day: 30))
        studio.acquisitionPrice = Money(euros: 118_000)
        studio.notaryFees = Money(euros: 9_100)
        studio.energyClass = .d
        studio.energyDiagnosticDate = date(LocalDate(year: 2021, month: 8, day: 20))

        for property in [flat, studio] {
            context.insert(property)
            property.owner = landlord
        }

        // Locataires
        let lea = Tenant(civility: .madam, firstName: "Léa", lastName: "Bernard")
        lea.email = "lea.bernard@example.com"
        lea.phone = "06 98 76 54 32"
        lea.birthDate = date(LocalDate(year: 1993, month: 4, day: 12))
        lea.birthPlace = "Grenoble"

        let hugo = Tenant(civility: .mister, firstName: "Hugo", lastName: "Petit")
        hugo.email = "hugo.petit@example.com"
        hugo.phone = "07 11 22 33 44"
        hugo.birthDate = date(LocalDate(year: 2004, month: 10, day: 3))
        hugo.birthPlace = "Annecy"
        context.insert(lea)
        context.insert(hugo)

        let visale = Guarantor(kind: .visale, organizationName: "Visale (Action Logement)")
        visale.visaleNumber = "V-2025-118204"
        context.insert(visale)
        visale.tenant = hugo

        // Baux
        let leaseStart = thisMonth.adding(months: -14).firstDay
        let flatLease = Lease(kind: .unfurnished, startDate: date(leaseStart), rent: Money(euros: 780), charges: Money(euros: 60), dueDay: 5)
        flatLease.deposit = Money(euros: 780)
        flatLease.irlQuarterKey = "2024-T4"
        flatLease.irlValueHundredths = 14_478
        flatLease.paymentMethod = .transfer

        let studioStartMonth = thisMonth.adding(months: -11)
        let studioStart = LocalDate(year: studioStartMonth.year, month: studioStartMonth.month, day: 15)
        let studioLease = Lease(kind: .furnished, startDate: date(studioStart), rent: Money(euros: 590), charges: Money(euros: 40), dueDay: 1)
        studioLease.chargesMode = .flatRate
        studioLease.durationMonths = 12
        studioLease.deposit = Money(euros: 1_180)
        studioLease.irlQuarterKey = "2025-T2"
        studioLease.irlValueHundredths = 14_577
        studioLease.paymentMethod = .transfer

        context.insert(flatLease)
        flatLease.property = flat
        flatLease.tenants = [lea]
        context.insert(studioLease)
        studioLease.property = studio
        studioLease.tenants = [hugo]
        visale.lease = studioLease

        try RentScheduleService(context: context, calendar: calendar).refresh(through: thisMonth.next)

        // Paiements
        let dues = try context.fetch(FetchDescriptor<RentDue>(sortBy: [SortDescriptor(\.dueDate)]))

        func pay(_ due: RentDue, _ amount: Money, on day: LocalDate, method: PaymentMethod, lease: Lease) {
            let payment = Payment(amount: amount, date: date(min(day, today)), method: method)
            context.insert(payment)
            payment.lease = lease
            let allocation = Allocation(amount: amount)
            context.insert(allocation)
            allocation.payment = payment
            allocation.due = due
        }

        for due in dues {
            guard let lease = due.lease, let period = due.period else { continue }
            let dueDay = LocalDate(due.dueDate, calendar: calendar)
            guard dueDay <= today else { continue }
            let monthsAgo = thisMonth.months(since: period)

            if lease === flatLease {
                // Léa paie toujours, sauf le mois en cours (retard).
                guard monthsAgo > 0 else { continue }
                pay(due, due.totalDue, on: dueDay.adding(days: monthsAgo % 3), method: .transfer, lease: lease)
            } else if lease === studioLease {
                // Hugo : aide au logement versée directement au bailleur + complément.
                if monthsAgo == 0 { continue } // mois en cours : en retard
                let housingAid = min(Money(euros: 180), due.totalDue)
                pay(due, housingAid, on: dueDay.adding(days: 4), method: .housingAid, lease: lease)
                let rest = due.totalDue - housingAid
                if monthsAgo == 1 {
                    // Mois dernier : paiement partiel.
                    pay(due, Money(euros: 150), on: dueDay.adding(days: 9), method: .transfer, lease: lease)
                } else if rest.isPositive {
                    pay(due, rest, on: dueDay.adding(days: 2), method: .transfer, lease: lease)
                }
            }
        }

        // Dépenses
        func expense(_ label: String, _ category: ExpenseCategory, _ euros: Int, _ day: LocalDate, _ property: RentalProperty, supplier: String = "") {
            guard day <= today else { return }
            let item = Expense(label: label, category: category, amount: Money(euros: euros), date: date(day), calendar: calendar)
            item.supplier = supplier
            context.insert(item)
            item.property = property
        }

        let lastOctoberYear = thisMonth.month >= 10 ? thisMonth.year : thisMonth.year - 1
        expense("Taxe foncière", .propertyTax, 862, LocalDate(year: lastOctoberYear, month: 10, day: 15), flat, supplier: "DGFiP")
        expense("Taxe foncière", .propertyTax, 598, LocalDate(year: lastOctoberYear, month: 10, day: 15), studio, supplier: "DGFiP")
        expense("TEOM (ordures ménagères)", .recoverableCharges, 148, LocalDate(year: lastOctoberYear, month: 10, day: 15), flat, supplier: "DGFiP")
        expense("Assurance PNO", .insurance, 132, LocalDate(year: thisMonth.year, month: 1, day: 10), flat, supplier: "MAIF")
        expense("Assurance PNO", .insurance, 96, LocalDate(year: thisMonth.year, month: 1, day: 10), studio, supplier: "MAIF")
        expense("Remplacement du chauffe-eau", .repairs, 1_240, thisMonth.adding(months: -4).firstDay.adding(days: 11), studio, supplier: "Plomberie Saône")
        expense("Réparation fuite évier", .repairs, 185, thisMonth.adding(months: -7).firstDay.adding(days: 3), flat, supplier: "Plomberie Saône")
        for quarter in 0..<4 {
            let day = thisMonth.adding(months: -1 - quarter * 3).firstDay
            expense("Appel de fonds copropriété", .condoProvisions, 210, day, flat, supplier: "Régie Foncia")
            expense("Appel de fonds copropriété", .condoProvisions, 145, day, studio, supplier: "Cabinet Gindre")
        }

        // Prêt
        let loan = Loan(
            bankName: "Crédit Mutuel",
            principal: Money(euros: 160_000),
            rateBasisPoints: 135,
            durationMonths: 240,
            startDate: date(LocalDate(year: 2019, month: 7, day: 5))
        )
        loan.monthlyPaymentCents = Money(euros: 761, cents: 10).cents
        loan.insuranceMonthlyCents = Money(euros: 24).cents
        context.insert(loan)
        loan.property = flat

        // Documents
        let dpe = RentalDocument(
            kind: .diagnostic,
            title: "DPE — classe C",
            date: date(LocalDate(year: 2019, month: 5, day: 2)),
            expiryDate: date(LocalDate(year: 2029, month: 5, day: 2))
        )
        let insurance = RentalDocument(
            kind: .insurance,
            title: "Attestation d'assurance habitation — Hugo Petit",
            date: date(today.adding(days: -345)),
            expiryDate: date(today.adding(days: 20))
        )
        let signedLease = RentalDocument(kind: .lease, title: "Bail meublé — Studio Part-Dieu", date: date(studioStart))
        signedLease.isSigned = true
        for document in [dpe, insurance, signedLease] {
            context.insert(document)
        }
        dpe.property = flat
        insurance.tenant = hugo
        insurance.property = studio
        signedLease.lease = studioLease
        signedLease.property = studio

        try context.save()
    }

    private static func deleteAll<T: PersistentModel>(_ type: T.Type, in context: ModelContext) throws {
        for object in try context.fetch(FetchDescriptor<T>()) {
            context.delete(object)
        }
    }
}
#endif
