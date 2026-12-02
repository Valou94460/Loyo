import SwiftUI

/// Carte « verre dépoli » : matériau translucide, liseré lumineux et ombre douce.
struct GlassCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 24
    var padding: CGFloat = 16

    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.ultraThinMaterial, in: shape)
            .overlay {
                shape.strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(colorScheme == .dark ? 0.22 : 0.85), .white.opacity(0.05)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
            }
            .shadow(color: .black.opacity(colorScheme == .dark ? 0.35 : 0.07), radius: 18, y: 8)
    }
}

/// Carte colorée (dégradé + grain + grand pictogramme en filigrane).
struct GradientCard<Content: View>: View {
    var gradient: LinearGradient
    var watermark: String?
    var cornerRadius: CGFloat = 26
    @ViewBuilder var content: Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .foregroundStyle(.white)
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                ZStack(alignment: .bottomTrailing) {
                    gradient
                    if let watermark {
                        Image(systemName: watermark)
                            .font(.system(size: 120, weight: .bold))
                            .foregroundStyle(.white.opacity(0.13))
                            .rotationEffect(.degrees(-12))
                            .offset(x: 26, y: 30)
                            .accessibilityHidden(true)
                    }
                    GrainOverlay(opacity: 0.22)
                }
                .clipShape(shape)
            }
            .overlay { shape.strokeBorder(.white.opacity(0.25), lineWidth: 1) }
            .shadow(color: .black.opacity(0.18), radius: 20, y: 10)
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 24, padding: CGFloat = 16) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius, padding: padding))
    }
}

/// Titre de section avec action facultative.
struct SectionHeader: View {
    let title: LocalizedStringKey
    var systemImage: String?

    var body: some View {
        HStack(spacing: 8) {
            if let systemImage {
                Image(systemName: systemImage)
                    .foregroundStyle(.loyoAccent)
            }
            Text(title)
                .font(.title3.weight(.bold))
            Spacer()
        }
        .accessibilityAddTraits(.isHeader)
        .padding(.top, 8)
    }
}

/// Pastille de statut d'échéance.
struct StatusPill: View {
    let status: DueStatusDisplay

    var body: some View {
        Label(status.label, systemImage: status.symbol)
            .font(.caption.weight(.semibold))
            .labelStyle(.titleAndIcon)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .foregroundStyle(status.tint)
            .background(status.tint.opacity(0.14), in: Capsule())
            .overlay { Capsule().strokeBorder(status.tint.opacity(0.25), lineWidth: 0.5) }
    }
}

/// Données d'affichage d'un statut (permet d'utiliser `StatusPill` hors échéances).
struct DueStatusDisplay {
    let label: String
    let symbol: String
    let tint: Color
}

/// Petite étiquette neutre (« 42 m² », « Meublé »…).
struct Chip: View {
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
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(.white.opacity(0.2), in: Capsule())
    }
}

/// Pastille ronde avec initiales sur dégradé (avatar de locataire).
struct InitialsAvatar: View {
    let initials: String
    var size: CGFloat = 44

    var body: some View {
        Text(initials)
            .font(.system(size: size * 0.38, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(LoyoGradient.sunset, in: Circle())
            .overlay { Circle().strokeBorder(.white.opacity(0.35), lineWidth: 1) }
            .accessibilityHidden(true)
    }
}

/// Pictogramme sur pastille dégradée (catégories, types de documents).
struct IconTile: View {
    let systemImage: String
    var gradient: LinearGradient = LoyoGradient.sunset
    var size: CGFloat = 40

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(gradient, in: RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// Anneau de progression (encaissé / attendu).
struct ProgressRing: View {
    let progress: Double
    var lineWidth: CGFloat = 10

    var body: some View {
        ZStack {
            Circle()
                .stroke(.white.opacity(0.25), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.001, min(progress, 1)))
                .stroke(.white, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.spring(duration: 0.8), value: progress)
        }
    }
}
