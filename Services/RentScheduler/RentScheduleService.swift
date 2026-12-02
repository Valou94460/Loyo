import Foundation
import LoyoCore
import SwiftData

/// Crée les échéances manquantes de chaque bail, de façon idempotente,
/// et fusionne les doublons qui peuvent apparaître après une synchronisation entre appareils.
@MainActor
struct RentScheduleService {
    let context: ModelContext
    var calendar: Calendar = .current

    /// Génère les échéances de tous les baux jusqu'à `lastPeriod` inclus.
    /// - Returns: le nombre d'échéances créées.
    @discardableResult
    func refresh(through lastPeriod: MonthPeriod) throws -> Int {
        let leases = try context.fetch(FetchDescriptor<Lease>())
        var created = 0
        var merged = 0
        for lease in leases {
            merged += mergeDuplicates(of: lease)
            created += generateMissingDues(for: lease, through: lastPeriod)
        }
        if created > 0 || merged > 0 {
            try context.save()
        }
        return created
    }

    /// Échéances du mois courant et du mois suivant (avis d'échéance anticipé).
    @discardableResult
    func refreshForToday() throws -> Int {
        try refresh(through: LocalDate.today(calendar: calendar).period.next)
    }

    func generateMissingDues(for lease: Lease, through lastPeriod: MonthPeriod) -> Int {
        // Un bail terminé sans date de fin connue ne génère plus rien.
        if lease.status == .ended && lease.endDate == nil { return 0 }

        let existingKeys = Set((lease.dues ?? []).map(\.periodKey))
        let schedule = RentScheduleCalculator.schedule(for: lease.terms(calendar: calendar), through: lastPeriod)
        var created = 0
        for scheduled in schedule where !existingKeys.contains(scheduled.period.key) {
            let due = RentDue(scheduled: scheduled, calendar: calendar)
            context.insert(due)
            due.lease = lease
            created += 1
        }
        return created
    }

    /// Conserve, pour chaque mois, l'échéance qui porte le plus de paiements ;
    /// les paiements des doublons y sont rattachés avant suppression.
    func mergeDuplicates(of lease: Lease) -> Int {
        let groups = Dictionary(grouping: lease.dues ?? [], by: \.periodKey)
        var removed = 0
        for (_, dues) in groups where dues.count > 1 {
            let ordered = dues.sorted { lhs, rhs in
                let lhsCount = lhs.allocations?.count ?? 0
                let rhsCount = rhs.allocations?.count ?? 0
                if lhsCount != rhsCount { return lhsCount > rhsCount }
                return lhs.createdAt < rhs.createdAt
            }
            guard let keeper = ordered.first else { continue }
            for duplicate in ordered.dropFirst() {
                for allocation in duplicate.allocations ?? [] {
                    allocation.due = keeper
                }
                for reminder in duplicate.reminders ?? [] {
                    reminder.due = keeper
                }
                keeper.isDeclaredUnpaid = keeper.isDeclaredUnpaid || duplicate.isDeclaredUnpaid
                context.delete(duplicate)
                removed += 1
            }
        }
        return removed
    }
}
