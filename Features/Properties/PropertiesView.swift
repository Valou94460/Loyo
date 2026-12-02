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

/// Carte d'un bien : dégradé selon le type, pictogramme en filigrane, loyer et occupation.
struct PropertyCard: View {
    let property: RentalProperty

    var body: some View {
        GradientCard(gradient: LoyoGradient.property(property.kind), watermark: property.kind.symbol) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(property.kind.label.uppercased())
                            .font(.caption2.weight(.bold))
                            .tracking(1.2)
                            .opacity(0.8)
                        Text(property.name)
                            .font(.title3.weight(.bold))
                            .lineLimit(2)
                        if !property.fullAddress.isEmpty {
                            Text(property.fullAddress)
                                .font(.footnote)
                                .opacity(0.85)
                                .lineLimit(1)
                        }
                    }
                    Spacer(minLength: 8)
                    if let energyClass = property.energyClass {
                        EnergyBadge(energyClass: energyClass)
                    }
                }

                HStack(spacing: 6) {
                    if property.surface > 0 {
                        Chip(text: "\(property.surface.formatted(.number.precision(.fractionLength(0...1)))) m²")
                    }
                    if property.rooms > 0 {
                        Chip(text: property.rooms == 1 ? String(localized: "1 pièce") : String(localized: "\(property.rooms) pièces"))
                    }
                    if property.isFurnished {
                        Chip(text: String(localized: "Meublé"), systemImage: "sofa.fill")
                    }
                }

                Divider().overlay(.white.opacity(0.3))

                if let lease = property.currentLease {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(lease.tenantNames)
                                .font(.subheadline.weight(.semibold))
                                .lineLimit(1)
                            Text(lease.kind.label)
                                .font(.caption)
                                .opacity(0.8)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(lease.monthlyTotal.formatted)
                                .font(.system(.headline, design: .rounded, weight: .bold))
                                .monospacedDigit()
                            Text("par mois CC")
                                .font(.caption2)
                                .opacity(0.8)
                        }
                    }
                } else {
                    Label("Vacant", systemImage: "key.horizontal")
                        .font(.subheadline.weight(.semibold))
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Étiquette énergie (DPE) aux couleurs officielles.
struct EnergyBadge: View {
    let energyClass: EnergyClass

    var body: some View {
        VStack(spacing: 0) {
            Text("DPE")
                .font(.system(size: 9, weight: .heavy, design: .rounded))
            Text(energyClass.label)
                .font(.system(.title3, design: .rounded, weight: .black))
        }
        .foregroundStyle(energyClass == .d || energyClass == .e ? Color.black.opacity(0.8) : .white)
        .frame(width: 44, height: 48)
        .background(energyClass.tint, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.white.opacity(0.6), lineWidth: 1.5) }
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
            IconTile(systemImage: systemImage, size: 64)
            Text(title)
                .font(.headline)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .glassCard()
    }
}

#Preview {
    PropertiesView()
        .previewEnvironment()
}
