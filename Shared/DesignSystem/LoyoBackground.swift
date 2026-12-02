import SwiftUI

/// Fond texturé de l'app : dégradé maillé (MeshGradient) qui ondule lentement,
/// recouvert d'un grain fin. L'animation s'arrête si « Réduire les animations » est activé.
struct LoyoBackground: View {
    var style: Style = .standard

    enum Style {
        /// Fond des écrans principaux, discret pour garder le contenu lisible.
        case standard
        /// Fond plus vif (cartes héros, onboarding).
        case vivid
    }

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 15, paused: reduceMotion)) { timeline in
            let time = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate
            MeshGradient(
                width: 3,
                height: 3,
                points: points(at: time),
                colors: colors,
                smoothsColors: true
            )
        }
        .overlay { GrainOverlay(opacity: style == .vivid ? 0.16 : 0.10) }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private func points(at time: TimeInterval) -> [SIMD2<Float>] {
        let t = Float(time)
        let drift = { (speed: Float, phase: Float) -> Float in 0.08 * sin(t * speed + phase) }
        return [
            [0, 0], [0.5, 0], [1, 0],
            [0, 0.5 + drift(0.21, 0)], [0.5 + drift(0.17, 1.3), 0.5 + drift(0.23, 2.1)], [1, 0.5 + drift(0.19, 4.2)],
            [0, 1], [0.5 + drift(0.13, 3.3), 1], [1, 1],
        ]
    }

    private var colors: [Color] {
        switch (style, colorScheme) {
        case (.standard, .dark):
            [
                Color(hex: 0x0D1020), Color(hex: 0x1A1438), Color(hex: 0x0D1020),
                Color(hex: 0x24123A), Color(hex: 0x111A33), Color(hex: 0x0B2A36),
                Color(hex: 0x0D1020), Color(hex: 0x1D1030), Color(hex: 0x0D1020),
            ]
        case (.standard, _):
            [
                Color(hex: 0xFBF6F0), Color(hex: 0xFFE9DC), Color(hex: 0xFBF6F0),
                Color(hex: 0xFFE1E6), Color(hex: 0xFBF6F0), Color(hex: 0xE3F4EE),
                Color(hex: 0xF4EEFF), Color(hex: 0xFBF6F0), Color(hex: 0xFFF1DA),
            ]
        case (.vivid, _):
            [
                Color(hex: 0xFF8A5B), Color(hex: 0xFF6B4A), Color(hex: 0xFF3D6E),
                Color(hex: 0xFF5E5E), Color(hex: 0xFF4D7A), Color(hex: 0xB044FF),
                Color(hex: 0xFF3D6E), Color(hex: 0x9B4DFF), Color(hex: 0x6A4DFF),
            ]
        }
    }
}

/// Grain de papier généré par un shader Metal, statique (calculé une seule fois par taille).
struct GrainOverlay: View {
    var opacity: Double = 0.1

    var body: some View {
        Rectangle()
            .fill(.white)
            .colorEffect(ShaderLibrary.loyoGrain())
            .blendMode(.softLight)
            .opacity(opacity)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

extension View {
    /// Applique le fond texturé Loyo derrière un écran (listes et formulaires compris).
    func loyoScreenBackground(_ style: LoyoBackground.Style = .standard) -> some View {
        scrollContentBackground(.hidden)
            .background { LoyoBackground(style: style) }
    }
}

#Preview {
    LoyoBackground()
}
