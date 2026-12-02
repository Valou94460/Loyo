import LoyoCore
import SwiftUI
import UIKit

/// Palette Loyo : un corail chaleureux sur fond crème (clair) ou bleu nuit (sombre),
/// avec des couleurs d'état lisibles dans les deux modes.
extension Color {
    // Marque
    static var loyoCoral: Color { Color(hex: 0xFF6B4A) }
    static var loyoSunset: Color { Color(hex: 0xFF3D6E) }
    static var loyoViolet: Color { Color(hex: 0x7B4DFF) }
    static var loyoTeal: Color { Color(hex: 0x14B8A6) }
    static var loyoIndigo: Color { Color(hex: 0x4F6BFF) }
    static var loyoAmber: Color { Color(hex: 0xFFB020) }

    // Fonds
    static var loyoCanvas: Color { Color(light: Color(hex: 0xFBF6F0), dark: Color(hex: 0x0D1020)) }
    static var loyoInk: Color { Color(light: Color(hex: 0x1C1B2E), dark: Color(hex: 0xF4F1FA)) }

    // États
    static var loyoPaid: Color { Color(light: Color(hex: 0x14A36B), dark: Color(hex: 0x3DDC97)) }
    static var loyoPartial: Color { Color(light: Color(hex: 0xD98A00), dark: Color(hex: 0xFFC145)) }
    static var loyoLate: Color { Color(light: Color(hex: 0xE5622B), dark: Color(hex: 0xFF8A5B)) }
    static var loyoUnpaid: Color { Color(light: Color(hex: 0xD92D3A), dark: Color(hex: 0xFF5C6A)) }
    static var loyoUpcoming: Color { Color(light: Color(hex: 0x5B6B8C), dark: Color(hex: 0xA9B6D3)) }

    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }

    init(light: Color, dark: Color) {
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light)
        })
    }
}

extension ShapeStyle where Self == Color {
    static var loyoAccent: Color { .loyoCoral }
}

/// Dégradés de marque réutilisés par les cartes.
enum LoyoGradient {
    static var sunset: LinearGradient {
        LinearGradient(
            colors: [.loyoCoral, .loyoSunset, .loyoViolet],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// Dégradé propre à chaque type de bien, pour reconnaître les cartes d'un coup d'œil.
    static func property(_ kind: PropertyKind) -> LinearGradient {
        let colors: [Color] = switch kind {
        case .apartment: [Color(hex: 0x4F6BFF), Color(hex: 0x9B5CFF)]
        case .house: [Color(hex: 0xFF8A3D), Color(hex: 0xFF3D6E)]
        case .parking: [Color(hex: 0x3E5C76), Color(hex: 0x748CAB)]
        case .commercial: [Color(hex: 0x0EA5A4), Color(hex: 0x22C55E)]
        case .garage: [Color(hex: 0x52525B), Color(hex: 0x8B8B99)]
        case .building: [Color(hex: 0x312E81), Color(hex: 0x6D28D9)]
        }
        return LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static func expense(_ category: ExpenseCategory) -> LinearGradient {
        let colors: [Color] = switch category {
        case .repairs: [Color(hex: 0xFF8A3D), Color(hex: 0xFF5B3D)]
        case .propertyTax: [Color(hex: 0x4F6BFF), Color(hex: 0x7B4DFF)]
        case .insurance: [Color(hex: 0x14B8A6), Color(hex: 0x0EA5E9)]
        case .condoProvisions, .condoAdjustment: [Color(hex: 0xA855F7), Color(hex: 0xEC4899)]
        case .loanCosts: [Color(hex: 0xF59E0B), Color(hex: 0xEF4444)]
        case .recoverableCharges: [Color(hex: 0x06B6D4), Color(hex: 0x3B82F6)]
        case .managementFees, .unrecoveredCharges, .nonDeductible, .other: [Color(hex: 0x64748B), Color(hex: 0x94A3B8)]
        }
        return LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

extension DueStatus {
    var tint: Color {
        switch self {
        case .upcoming: .loyoUpcoming
        case .paid: .loyoPaid
        case .partial: .loyoPartial
        case .late: .loyoLate
        case .unpaid: .loyoUnpaid
        }
    }
}

extension EnergyClass {
    /// Couleurs officielles de l'étiquette énergie.
    var tint: Color {
        switch self {
        case .a: Color(hex: 0x009C6D)
        case .b: Color(hex: 0x52B153)
        case .c: Color(hex: 0x78BD76)
        case .d: Color(hex: 0xF4E70F)
        case .e: Color(hex: 0xF0B50F)
        case .f: Color(hex: 0xEB8235)
        case .g: Color(hex: 0xD7221F)
        }
    }
}
