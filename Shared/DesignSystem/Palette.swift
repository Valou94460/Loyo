import LoyoCore
import SwiftUI
import UIKit

/// Palette Loyo : fond gris très clair, cartes blanches, un seul bleu d'accent.
/// Les couleurs vives sont réservées aux statuts (payé, partiel, impayé…).
extension Color {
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

/// Déclarées sur `ShapeStyle` pour s'écrire `.loyoAccent` aussi bien là où une `Color`
/// est attendue que dans `foregroundStyle(_:)`.
extension ShapeStyle where Self == Color {
    // Accent
    static var loyoAccent: Color { Color(light: Color(hex: 0x2563EB), dark: Color(hex: 0x5B8DEF)) }
    static var loyoAccentSoft: Color { Color(light: Color(hex: 0xEAF1FE), dark: Color(hex: 0x5B8DEF, opacity: 0.16)) }

    // Surfaces
    static var loyoCanvas: Color { Color(light: Color(hex: 0xF5F6F8), dark: Color(hex: 0x0B0C0F)) }
    static var loyoSurface: Color { Color(light: .white, dark: Color(hex: 0x17191E)) }
    static var loyoLine: Color { Color(light: Color(hex: 0xE7E9EE), dark: Color(hex: 0x262A31)) }

    // États
    static var loyoPaid: Color { Color(light: Color(hex: 0x16A34A), dark: Color(hex: 0x34C46E)) }
    static var loyoPartial: Color { Color(light: Color(hex: 0xD97706), dark: Color(hex: 0xF5A524)) }
    static var loyoLate: Color { Color(light: Color(hex: 0xEA580C), dark: Color(hex: 0xFB8A4C)) }
    static var loyoUnpaid: Color { Color(light: Color(hex: 0xDC2626), dark: Color(hex: 0xF25757)) }
    static var loyoUpcoming: Color { Color(light: Color(hex: 0x6B7280), dark: Color(hex: 0x9CA3AF)) }
}

extension ExpenseCategory {
    /// Teinte discrète de la pastille de catégorie.
    var tint: Color {
        switch self {
        case .repairs: .loyoPartial
        case .insurance: .loyoPaid
        case .propertyTax, .recoverableCharges, .condoProvisions, .condoAdjustment: .loyoAccent
        case .loanCosts: .loyoLate
        case .managementFees, .unrecoveredCharges, .nonDeductible, .other: .loyoUpcoming
        }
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
