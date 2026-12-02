import Foundation
import LoyoCore

// Les énumérations sont stockées en `String` (rawValue anglaise stable) dans les modèles SwiftData :
// compatibles `#Predicate` et CloudKit, et sans risque si un cas est ajouté plus tard.
// Les libellés passent par `String(localized:)` pour alimenter le String Catalog.

protocol LabeledEnum: CaseIterable, Identifiable, Hashable, Sendable, RawRepresentable where RawValue == String {
    var label: String { get }
}

extension LabeledEnum {
    var id: String { rawValue }
}

enum LandlordKind: String, LabeledEnum {
    case individual, sci

    var label: String {
        switch self {
        case .individual: String(localized: "Particulier")
        case .sci: String(localized: "SCI")
        }
    }
}

enum PropertyKind: String, LabeledEnum {
    case apartment, house, parking, commercial, garage, building

    var label: String {
        switch self {
        case .apartment: String(localized: "Appartement")
        case .house: String(localized: "Maison")
        case .parking: String(localized: "Parking")
        case .commercial: String(localized: "Local")
        case .garage: String(localized: "Garage")
        case .building: String(localized: "Immeuble")
        }
    }

    var symbol: String {
        switch self {
        case .apartment: "building"
        case .house: "house"
        case .parking: "parkingsign"
        case .commercial: "storefront"
        case .garage: "door.garage.closed"
        case .building: "building.2"
        }
    }
}

enum Civility: String, LabeledEnum {
    case mister, madam, unspecified

    var label: String {
        switch self {
        case .mister: String(localized: "M.")
        case .madam: String(localized: "Mme")
        case .unspecified: ""
        }
    }
}

enum GuarantorKind: String, LabeledEnum {
    case person, visale, organization

    var label: String {
        switch self {
        case .person: String(localized: "Personne physique")
        case .visale: String(localized: "Visale")
        case .organization: String(localized: "Organisme")
        }
    }
}

enum LeaseKind: String, LabeledEnum {
    case unfurnished, furnished, mobility, student, parking, other

    var label: String {
        switch self {
        case .unfurnished: String(localized: "Location vide")
        case .furnished: String(localized: "Location meublée")
        case .mobility: String(localized: "Bail mobilité")
        case .student: String(localized: "Bail étudiant")
        case .parking: String(localized: "Parking / garage")
        case .other: String(localized: "Autre / commercial")
        }
    }

    /// Un modèle de bail PDF est fourni (le bail commercial sort du cadre de la loi de 1989).
    var hasLeaseTemplate: Bool { self != .other }
}

enum ChargesMode: String, LabeledEnum {
    case provision, flatRate

    var label: String {
        switch self {
        case .provision: String(localized: "Provision avec régularisation")
        case .flatRate: String(localized: "Forfait")
        }
    }
}

enum PaymentMethod: String, LabeledEnum {
    case transfer, directDebit, check, cash, housingAid, other

    var label: String {
        switch self {
        case .transfer: String(localized: "Virement")
        case .directDebit: String(localized: "Prélèvement")
        case .check: String(localized: "Chèque")
        case .cash: String(localized: "Espèces")
        case .housingAid: String(localized: "CAF / tiers payant")
        case .other: String(localized: "Autre")
        }
    }

    var symbol: String {
        switch self {
        case .transfer: "arrow.left.arrow.right"
        case .directDebit: "arrow.down.circle"
        case .check: "signature"
        case .cash: "banknote"
        case .housingAid: "building.columns"
        case .other: "ellipsis.circle"
        }
    }
}

enum LeaseStatus: String, LabeledEnum {
    case active, notice, ended

    var label: String {
        switch self {
        case .active: String(localized: "Actif")
        case .notice: String(localized: "Préavis")
        case .ended: String(localized: "Terminé")
        }
    }
}

enum RevisionStatus: String, LabeledEnum {
    case proposed, applied, abandoned

    var label: String {
        switch self {
        case .proposed: String(localized: "Proposée")
        case .applied: String(localized: "Appliquée")
        case .abandoned: String(localized: "Abandonnée")
        }
    }
}

enum SettlementStatus: String, LabeledEnum {
    case draft, validated

    var label: String {
        switch self {
        case .draft: String(localized: "Brouillon")
        case .validated: String(localized: "Validée")
        }
    }
}

enum ReminderLevel: String, LabeledEnum {
    case friendly, firm, formalNotice

    var label: String {
        switch self {
        case .friendly: String(localized: "Relance amiable")
        case .firm: String(localized: "Relance ferme")
        case .formalNotice: String(localized: "Mise en demeure")
        }
    }
}

enum ExpenseCategory: String, LabeledEnum {
    case managementFees
    case insurance
    case repairs
    case unrecoveredCharges
    case propertyTax
    case condoProvisions
    case condoAdjustment
    case loanCosts
    case recoverableCharges
    case nonDeductible
    case other

    var label: String {
        switch self {
        case .managementFees: String(localized: "Frais de gestion")
        case .insurance: String(localized: "Assurance (PNO, loyers impayés)")
        case .repairs: String(localized: "Travaux et entretien")
        case .unrecoveredCharges: String(localized: "Charges non récupérées")
        case .propertyTax: String(localized: "Taxe foncière")
        case .condoProvisions: String(localized: "Provisions de copropriété")
        case .condoAdjustment: String(localized: "Régularisation de copropriété")
        case .loanCosts: String(localized: "Intérêts et frais d'emprunt")
        case .recoverableCharges: String(localized: "Charges récupérables")
        case .nonDeductible: String(localized: "Non déductible")
        case .other: String(localized: "Autre")
        }
    }

    var symbol: String {
        switch self {
        case .managementFees: "briefcase"
        case .insurance: "shield.lefthalf.filled"
        case .repairs: "wrench.and.screwdriver"
        case .unrecoveredCharges: "arrow.uturn.left.circle"
        case .propertyTax: "building.columns"
        case .condoProvisions: "person.3"
        case .condoAdjustment: "arrow.triangle.2.circlepath"
        case .loanCosts: "percent"
        case .recoverableCharges: "drop"
        case .nonDeductible: "nosign"
        case .other: "ellipsis.circle"
        }
    }

    /// Ligne indicative de la déclaration 2044 (à revérifier chaque année, cf. paramètres fiscaux).
    var form2044Line: String? {
        switch self {
        case .managementFees: "221"
        case .insurance: "223"
        case .repairs: "224"
        case .unrecoveredCharges: "225"
        case .propertyTax: "227"
        case .condoProvisions: "229"
        case .condoAdjustment: "230"
        case .loanCosts: "250"
        case .recoverableCharges, .nonDeductible, .other: nil
        }
    }

    /// Récupérable sur le locataire par défaut (modifiable dépense par dépense).
    var isRecoverableByDefault: Bool { self == .recoverableCharges }
}

enum InterventionStatus: String, LabeledEnum {
    case todo, inProgress, done

    var label: String {
        switch self {
        case .todo: String(localized: "À faire")
        case .inProgress: String(localized: "En cours")
        case .done: String(localized: "Terminé")
        }
    }
}

enum AttachmentKind: String, LabeledEnum {
    case photo, identity, addressProof, employment, income, taxNotice, invoice, pdf, other

    var label: String {
        switch self {
        case .photo: String(localized: "Photo")
        case .identity: String(localized: "Pièce d'identité")
        case .addressProof: String(localized: "Justificatif de domicile")
        case .employment: String(localized: "Justificatif d'activité")
        case .income: String(localized: "Justificatif de ressources")
        case .taxNotice: String(localized: "Avis d'imposition")
        case .invoice: String(localized: "Facture")
        case .pdf: String(localized: "PDF")
        case .other: String(localized: "Autre")
        }
    }
}

enum DocumentKind: String, LabeledEnum {
    case lease, receipt, rentNotice, inspection, inventory, diagnostic, insurance, letter, certificate, other

    var label: String {
        switch self {
        case .lease: String(localized: "Bail")
        case .receipt: String(localized: "Quittance")
        case .rentNotice: String(localized: "Avis d'échéance")
        case .inspection: String(localized: "État des lieux")
        case .inventory: String(localized: "Inventaire")
        case .diagnostic: String(localized: "Diagnostic")
        case .insurance: String(localized: "Assurance")
        case .letter: String(localized: "Courrier")
        case .certificate: String(localized: "Attestation")
        case .other: String(localized: "Autre")
        }
    }

    var symbol: String {
        switch self {
        case .lease: "signature"
        case .receipt: "checkmark.seal"
        case .rentNotice: "envelope.open"
        case .inspection: "checklist"
        case .inventory: "sofa"
        case .diagnostic: "leaf"
        case .insurance: "shield.lefthalf.filled"
        case .letter: "envelope"
        case .certificate: "rosette"
        case .other: "doc"
        }
    }
}

enum InspectionKind: String, LabeledEnum {
    case entry, exit

    var label: String {
        switch self {
        case .entry: String(localized: "Entrée")
        case .exit: String(localized: "Sortie")
        }
    }
}

enum ItemCondition: String, LabeledEnum {
    case new, good, worn, poor

    var label: String {
        switch self {
        case .new: String(localized: "Neuf")
        case .good: String(localized: "Bon état")
        case .worn: String(localized: "Usé")
        case .poor: String(localized: "Mauvais état")
        }
    }
}

enum EnergyClass: String, LabeledEnum {
    case a = "A", b = "B", c = "C", d = "D", e = "E", f = "F", g = "G"

    var label: String { rawValue }

    /// Loyer gelé (révision, relocation, renouvellement) pour les logements F et G.
    var rentIsFrozen: Bool { self == .f || self == .g }
}

extension DueStatus {
    var label: String {
        switch self {
        case .upcoming: String(localized: "À venir")
        case .paid: String(localized: "Payé")
        case .partial: String(localized: "Partiel")
        case .late: String(localized: "En retard")
        case .unpaid: String(localized: "Impayé")
        }
    }

    var symbol: String {
        switch self {
        case .upcoming: "clock"
        case .paid: "checkmark.circle.fill"
        case .partial: "circle.lefthalf.filled"
        case .late: "exclamationmark.circle.fill"
        case .unpaid: "xmark.octagon.fill"
        }
    }
}

extension PaymentTiming {
    var label: String {
        switch self {
        case .inAdvance: String(localized: "À échoir (début de mois)")
        case .inArrears: String(localized: "À terme échu (mois suivant)")
        }
    }
}
