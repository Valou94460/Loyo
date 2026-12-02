import LoyoCore
import SwiftData
import SwiftUI

/// Liste des locataires (segment « Locataires » de l'onglet Biens).
struct TenantList: View {
    @Query(
        filter: #Predicate<Tenant> { !$0.isArchived },
        sort: [SortDescriptor(\Tenant.lastName), SortDescriptor(\Tenant.firstName)]
    ) private var tenants: [Tenant]

    var body: some View {
        if tenants.isEmpty {
            EmptyStateCard(
                title: "Aucun locataire",
                message: "Les locataires apparaîtront ici dès la création d'un bail.",
                systemImage: "person.2"
            )
        } else {
            LazyVStack(spacing: 12) {
                ForEach(tenants) { tenant in
                    TenantRow(tenant: tenant)
                }
            }
        }
    }
}

private struct TenantRow: View {
    let tenant: Tenant

    var body: some View {
        let today = LocalDate.today()
        let lease = tenant.currentLease
        let openDues = (lease?.dues ?? []).filter {
            $0.remaining.isPositive && LocalDate($0.dueDate) < today
        }
        HStack(spacing: 14) {
            InitialsAvatar(initials: tenant.initials, size: 50)
            VStack(alignment: .leading, spacing: 4) {
                Text(tenant.formalName)
                    .font(.headline)
                    .lineLimit(1)
                if let lease {
                    Label(lease.property?.name ?? "", systemImage: lease.property?.kind.symbol ?? "house")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                } else {
                    Text("Aucun bail en cours")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if !(tenant.guarantors ?? []).isEmpty {
                    Label("Garant : \(tenant.guarantors?.first?.displayName ?? "")", systemImage: "person.badge.shield.checkmark")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            if lease != nil {
                if openDues.isEmpty {
                    StatusPill(status: DueStatus.paid.display)
                } else {
                    let worst: DueStatus = openDues.contains { $0.status(today: today) == .unpaid } ? .unpaid : .late
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(openDues.map(\.remaining).sum().formatted)
                            .font(.system(.subheadline, design: .rounded, weight: .bold))
                            .foregroundStyle(worst.tint)
                            .monospacedDigit()
                        StatusPill(status: worst.display)
                    }
                }
            }
        }
        .glassCard(cornerRadius: 22, padding: 14)
        .accessibilityElement(children: .combine)
    }
}
