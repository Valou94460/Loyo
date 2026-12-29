import LoyoCore
import SwiftData
import SwiftUI

/// Onglet « Biens » : biens et locataires.
struct PropertiesView: View {
    enum Segment: String, CaseIterable, Identifiable {
        case properties, tenants
        var id: String { rawValue }
        var title: LocalizedStringKey {
            switch self {
            case .properties: "Biens"
            case .tenants: "Locataires"
            }
        }
    }

    @State private var segment: Segment = .properties

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Picker("Affichage", selection: $segment) {
                        ForEach(Segment.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    switch segment {
                    case .properties: PropertyList()
                    case .tenants: TenantList()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
            .loyoScreenBackground()
            .navigationTitle(Text(segment.title))
        }
    }
}

private struct PropertyList: View {
    @Query(
        filter: #Predicate<RentalProperty> { !$0.isArchived },
        sort: \RentalProperty.name
    ) private var properties: [RentalProperty]

    var body: some View {
        if properties.isEmpty {
            EmptyStateCard(
                title: "Aucun bien pour l'instant",
                message: "Ajoutez votre premier bien pour suivre loyers, dépenses et documents.",
                systemImage: "house.lodge"
            )
        } else {
            LazyVStack(spacing: 14) {
                ForEach(properties) { property in
                    PropertyCard(property: property)
                }
            }
        }
    }
}

/// Carte d'un bien : pictogramme, adresse, DPE, puis locataire et loyer.
struct PropertyCard: View {
    let property: RentalProperty

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                IconTile(systemImage: property.kind.symbol)
                VStack(alignment: .leading, spacing: 2) {
                    Text(property.kind.label)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    Text(property.name)
                        .font(.headline)
                        .lineLimit(2)
                    if !property.fullAddress.isEmpty {
                        Text(property.fullAddress)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    HStack(spacing: 6) {
                        if property.surface > 0 {
                            Tag(text: "\(property.surface.formatted(.number.precision(.fractionLength(0...1)))) m²")
                        }
                        if property.rooms > 0 {
                            Tag(text: property.rooms == 1 ? String(localized: "1 pièce") : String(localized: "\(property.rooms) pièces"))
                        }
                        if property.isFurnished {
                            Tag(text: String(localized: "Meublé"), systemImage: "sofa")
                        }
                    }
                    .padding(.top, 8)
                }
                Spacer(minLength: 8)
                if let energyClass = property.energyClass {
                    EnergyBadge(energyClass: energyClass)
                }
            }
            .padding(16)

            Divider().overlay(Color.loyoLine)

            Group {
                if let lease = property.currentLease {
                    HStack(spacing: 10) {
                        InitialsAvatar(initials: lease.tenants?.first?.initials ?? "?", size: 32)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(lease.tenantNames)
                                .font(.subheadline.weight(.medium))
                                .lineLimit(1)
                            Text(lease.kind.label)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(lease.monthlyTotal.formatted)
                                .font(.subheadline.weight(.semibold))
                                .monospacedDigit()
                            Text("par mois CC")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                } else {
                    Label("Vacant", systemImage: "key")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .loyoCard(padding: 0)
        .accessibilityElement(children: .combine)
    }
}

/// Étiquette énergie (DPE) aux couleurs officielles.
struct EnergyBadge: View {
    let energyClass: EnergyClass

    var body: some View {
        Text(energyClass.label)
            .font(.subheadline.weight(.bold))
            .foregroundStyle(energyClass == .d || energyClass == .e ? Color.black.opacity(0.75) : .white)
            .frame(width: 30, height: 30)
            .background(energyClass.tint, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .accessibilityLabel("Classe énergie \(energyClass.label)")
    }
}

/// Carte d'état vide, cohérente avec le style des autres cartes.
struct EmptyStateCard: View {
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    let systemImage: String

    var body: some View {
        VStack(spacing: 12) {
            IconTile(systemImage: systemImage, size: 56)
            Text(title)
                .font(.headline)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .loyoCard()
    }
}

#Preview {
    PropertiesView()
        .previewEnvironment()
}
