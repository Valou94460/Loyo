import SwiftUI

/// Carte blanche à fin liseré : la surface de base de l'app.
struct LoyoCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 16
    var padding: CGFloat = 16

    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.loyoSurface, in: shape)
            .overlay { shape.strokeBorder(Color.loyoLine, lineWidth: 1) }
            .shadow(color: .black.opacity(colorScheme == .dark ? 0 : 0.04), radius: 6, y: 2)
    }
}

extension View {
    func loyoCard(cornerRadius: CGFloat = 16, padding: CGFloat = 16) -> some View {
        modifier(LoyoCardModifier(cornerRadius: cornerRadius, padding: padding))
    }
}

/// Carte pleine couleur d'accent, texte blanc : un seul élément fort par écran (chiffre du mois).
struct HeroCard<Content: View>: View {
    @ViewBuilder var content: Content

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        content
            .foregroundStyle(.white)
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                colorScheme == .dark ? Color(hex: 0x1E3A8A) : Color(hex: 0x2563EB),
                in: RoundedRectangle(cornerRadius: 20, style: .continuous)
            )
            .shadow(color: Color(hex: 0x2563EB).opacity(colorScheme == .dark ? 0 : 0.22), radius: 14, y: 6)
    }
}

/// Barre de progression fine et arrondie.
struct ProgressBar: View {
    let progress: Double
    var tint: Color = .white
    var track: Color = .white.opacity(0.25)
    var height: CGFloat = 8

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                Capsule()
                    .fill(tint)
                    .frame(width: proxy.size.width * max(0, min(progress, 1)))
                    .animation(.spring(duration: 0.6), value: progress)
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

/// Titre de section, avec lien facultatif à droite.
struct SectionHeader: View {
    let title: LocalizedStringKey
    var actionTitle: LocalizedStringKey?
    var action: (() -> Void)?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.headline)
            Spacer()
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(.subheadline)
            }
        }
        .accessibilityAddTraits(.isHeader)
        .padding(.top, 10)
        .padding(.horizontal, 4)
    }
}

/// Pastille de statut d'échéance : point de couleur + libellé sur fond teinté.
struct StatusPill: View {
    let status: DueStatusDisplay

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(status.tint)
                .frame(width: 6, height: 6)
            Text(status.label)
        }
        .font(.caption.weight(.semibold))
        .padding(.leading, 8)
        .padding(.trailing, 9)
        .padding(.vertical, 3)
        .foregroundStyle(status.tint)
        .background(status.tint.opacity(0.12), in: Capsule())
    }
}

/// Données d'affichage d'un statut (permet d'utiliser `StatusPill` hors échéances).
struct DueStatusDisplay {
    let label: String
    let symbol: String
    let tint: Color
}

/// Petite étiquette neutre (« 42 m² », « Meublé »…).
struct Tag: View {
    let text: String
    var systemImage: String?

    var body: some View {
        HStack(spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage)
            }
            Text(text)
        }
        .font(.caption.weight(.medium))
        .foregroundStyle(.secondary)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(Color.loyoUpcoming.opacity(0.12), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
    }
}

/// Pastille ronde avec initiales (avatar de locataire).
struct InitialsAvatar: View {
    let initials: String
    var size: CGFloat = 40

    var body: some View {
        Text(initials)
            .font(.system(size: size * 0.36, weight: .semibold))
            .foregroundStyle(Color.loyoAccent)
            .frame(width: size, height: size)
            .background(Color.loyoAccentSoft, in: Circle())
            .accessibilityHidden(true)
    }
}

/// Pictogramme sur pastille teintée (catégories, types de documents).
struct IconTile: View {
    let systemImage: String
    var tint: Color = .loyoAccent
    var size: CGFloat = 40

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: size * 0.45, weight: .medium))
            .foregroundStyle(tint)
            .frame(width: size, height: size)
            .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
            .accessibilityHidden(true)
    }
}
