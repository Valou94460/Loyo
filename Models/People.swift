import Foundation
import SwiftData

/// Bailleur (particulier ou SCI). Sa signature et son logo sont utilisés dans les PDF.
@Model
final class Landlord {
    var uuid: UUID = UUID()
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
    var kindRaw: String = LandlordKind.individual.rawValue
    var displayName: String = ""
    var companyName: String = ""
    var siren: String = ""
    var street: String = ""
    var postalCode: String = ""
    var city: String = ""
    var email: String = ""
    var phone: String = ""
    @Attribute(.externalStorage) var signatureImage: Data?
    @Attribute(.externalStorage) var logoImage: Data?

    @Relationship(deleteRule: .nullify, inverse: \RentalProperty.owner)
    var properties: [RentalProperty]? = []

    init(displayName: String, kind: LandlordKind = .individual) {
        self.displayName = displayName
        self.kindRaw = kind.rawValue
    }

    var kind: LandlordKind {
        get { LandlordKind(rawValue: kindRaw) ?? .individual }
        set { kindRaw = newValue.rawValue }
    }
}

/// Locataire. Un locataire peut avoir plusieurs baux (historique, colocation).
@Model
final class Tenant {
    var uuid: UUID = UUID()
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
    var isArchived: Bool = false
    var civilityRaw: String = Civility.unspecified.rawValue
    var firstName: String = ""
    var lastName: String = ""
    var birthDate: Date?
    var birthPlace: String = ""
    var email: String = ""
    var phone: String = ""
    var previousAddress: String = ""
    var notes: String = ""

    /// Inverse déclaré sur `Lease.tenants` (relation n-n).
    var leases: [Lease]? = []

    @Relationship(deleteRule: .cascade, inverse: \Guarantor.tenant)
    var guarantors: [Guarantor]? = []

    @Relationship(deleteRule: .cascade, inverse: \Attachment.tenant)
    var attachments: [Attachment]? = []

    @Relationship(deleteRule: .nullify, inverse: \RentalDocument.tenant)
    var documents: [RentalDocument]? = []

    init(civility: Civility = .unspecified, firstName: String, lastName: String) {
        self.civilityRaw = civility.rawValue
        self.firstName = firstName
        self.lastName = lastName
    }

    var civility: Civility {
        get { Civility(rawValue: civilityRaw) ?? .unspecified }
        set { civilityRaw = newValue.rawValue }
    }

    /// « Léa Bernard ».
    var fullName: String {
        [firstName, lastName].filter { !$0.isEmpty }.joined(separator: " ")
    }

    /// « Mme Léa Bernard » (pour les courriers et PDF).
    var formalName: String {
        [civility.label, fullName].filter { !$0.isEmpty }.joined(separator: " ")
    }

    var initials: String {
        let letters = [firstName.first, lastName.first].compactMap { $0 }
        return letters.isEmpty ? "?" : String(letters).uppercased()
    }

    /// Bail en cours le plus récent.
    var currentLease: Lease? {
        (leases ?? [])
            .filter { $0.status != .ended }
            .max { $0.startDate < $1.startDate }
    }
}

/// Garant d'un locataire (personne physique, Visale, organisme), rattaché au bail cautionné.
@Model
final class Guarantor {
    var uuid: UUID = UUID()
    var createdAt: Date = Date()
    var kindRaw: String = GuarantorKind.person.rawValue
    var civilityRaw: String = Civility.unspecified.rawValue
    var firstName: String = ""
    var lastName: String = ""
    var organizationName: String = ""
    var visaleNumber: String = ""
    var email: String = ""
    var phone: String = ""
    var street: String = ""
    var postalCode: String = ""
    var city: String = ""

    var tenant: Tenant?
    var lease: Lease?

    @Relationship(deleteRule: .cascade, inverse: \Attachment.guarantor)
    var attachments: [Attachment]? = []

    init(kind: GuarantorKind, firstName: String = "", lastName: String = "", organizationName: String = "") {
        self.kindRaw = kind.rawValue
        self.firstName = firstName
        self.lastName = lastName
        self.organizationName = organizationName
    }

    var kind: GuarantorKind {
        get { GuarantorKind(rawValue: kindRaw) ?? .person }
        set { kindRaw = newValue.rawValue }
    }

    var displayName: String {
        switch kind {
        case .person:
            [firstName, lastName].filter { !$0.isEmpty }.joined(separator: " ")
        case .visale, .organization:
            organizationName.isEmpty ? kind.label : organizationName
        }
    }
}
