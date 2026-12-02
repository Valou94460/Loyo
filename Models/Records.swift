import Foundation
import SwiftData

/// Fichier joint (photo, scan, PDF). Le contenu est stocké hors de la base
/// (`externalStorage`) et synchronisé par CloudKit sous forme d'asset.
@Model
final class Attachment {
    var uuid: UUID = UUID()
    var createdAt: Date = Date()
    @Attribute(.externalStorage) var data: Data?
    var fileName: String = ""
    var mimeType: String = ""
    var kindRaw: String = AttachmentKind.other.rawValue

    // Propriétaire possible (un seul renseigné). Les inverses sont déclarés côté propriétaire.
    var property: RentalProperty?
    var tenant: Tenant?
    var guarantor: Guarantor?
    var expense: Expense?
    var document: RentalDocument?
    var inspectionItem: InspectionItem?
    var intervention: Intervention?

    init(data: Data, fileName: String, mimeType: String, kind: AttachmentKind) {
        self.data = data
        self.fileName = fileName
        self.mimeType = mimeType
        self.kindRaw = kind.rawValue
    }

    var kind: AttachmentKind {
        get { AttachmentKind(rawValue: kindRaw) ?? .other }
        set { kindRaw = newValue.rawValue }
    }
}

/// Document classé (bail signé, diagnostic, attestation d'assurance…), avec date d'expiration éventuelle.
@Model
final class RentalDocument {
    var uuid: UUID = UUID()
    var createdAt: Date = Date()
    var kindRaw: String = DocumentKind.other.rawValue
    var title: String = ""
    var date: Date = Date()
    var expiryDate: Date?
    var isSigned: Bool = false
    var notes: String = ""

    var property: RentalProperty?
    var tenant: Tenant?
    var lease: Lease?

    @Relationship(deleteRule: .cascade, inverse: \Attachment.document)
    var file: Attachment?

    init(kind: DocumentKind, title: String, date: Date, expiryDate: Date? = nil) {
        self.kindRaw = kind.rawValue
        self.title = title
        self.date = date
        self.expiryDate = expiryDate
    }

    var kind: DocumentKind {
        get { DocumentKind(rawValue: kindRaw) ?? .other }
        set { kindRaw = newValue.rawValue }
    }
}

/// État des lieux d'entrée ou de sortie.
/// La comparaison entrée/sortie se fait via l'état des lieux d'entrée du même bail.
@Model
final class Inspection {
    var uuid: UUID = UUID()
    var createdAt: Date = Date()
    var kindRaw: String = InspectionKind.entry.rawValue
    var date: Date = Date()
    var generalComment: String = ""
    var waterMeter: String = ""
    var electricityMeter: String = ""
    var gasMeter: String = ""
    var keysCount: Int = 0
    @Attribute(.externalStorage) var landlordSignature: Data?
    @Attribute(.externalStorage) var tenantSignature: Data?
    var signedAt: Date?

    var lease: Lease?

    @Relationship(deleteRule: .cascade, inverse: \InspectionRoom.inspection)
    var rooms: [InspectionRoom]? = []

    init(kind: InspectionKind, date: Date) {
        self.kindRaw = kind.rawValue
        self.date = date
    }

    var kind: InspectionKind {
        get { InspectionKind(rawValue: kindRaw) ?? .entry }
        set { kindRaw = newValue.rawValue }
    }

    /// CloudKit ne conserve pas l'ordre des relations : tri explicite.
    var sortedRooms: [InspectionRoom] {
        (rooms ?? []).sorted { $0.sortIndex < $1.sortIndex }
    }
}

@Model
final class InspectionRoom {
    var uuid: UUID = UUID()
    var name: String = ""
    var sortIndex: Int = 0

    var inspection: Inspection?

    @Relationship(deleteRule: .cascade, inverse: \InspectionItem.room)
    var items: [InspectionItem]? = []

    init(name: String, sortIndex: Int) {
        self.name = name
        self.sortIndex = sortIndex
    }

    var sortedItems: [InspectionItem] {
        (items ?? []).sorted { $0.sortIndex < $1.sortIndex }
    }
}

@Model
final class InspectionItem {
    var uuid: UUID = UUID()
    var name: String = ""
    var conditionRaw: String = ItemCondition.good.rawValue
    var comment: String = ""
    var sortIndex: Int = 0

    var room: InspectionRoom?

    @Relationship(deleteRule: .cascade, inverse: \Attachment.inspectionItem)
    var photos: [Attachment]? = []

    init(name: String, condition: ItemCondition = .good, sortIndex: Int) {
        self.name = name
        self.conditionRaw = condition.rawValue
        self.sortIndex = sortIndex
    }

    var condition: ItemCondition {
        get { ItemCondition(rawValue: conditionRaw) ?? .good }
        set { conditionRaw = newValue.rawValue }
    }
}

/// Élément d'inventaire du mobilier (location meublée, décret n° 2015-981).
@Model
final class InventoryItem {
    var uuid: UUID = UUID()
    var roomName: String = ""
    var label: String = ""
    var quantity: Int = 1
    var conditionRaw: String = ItemCondition.good.rawValue
    /// Fait partie de la liste minimale obligatoire.
    var isMandatoryItem: Bool = false
    var sortIndex: Int = 0

    var lease: Lease?

    init(roomName: String, label: String, quantity: Int = 1, isMandatoryItem: Bool = false, sortIndex: Int) {
        self.roomName = roomName
        self.label = label
        self.quantity = quantity
        self.isMandatoryItem = isMandatoryItem
        self.sortIndex = sortIndex
    }

    var condition: ItemCondition {
        get { ItemCondition(rawValue: conditionRaw) ?? .good }
        set { conditionRaw = newValue.rawValue }
    }
}

/// Indice de référence des loyers (INSEE), amorcé depuis `IRL.json` et complétable à la main.
@Model
final class IRLIndex {
    /// « 2025-T3 ».
    var quarterKey: String = ""
    var year: Int = 0
    var quarter: Int = 0
    /// Valeur en centièmes (`14577` = 145,77).
    var valueHundredths: Int = 0
    var publishedOn: Date?
    var isUserEntered: Bool = false

    init(year: Int, quarter: Int, valueHundredths: Int, isUserEntered: Bool = false) {
        self.year = year
        self.quarter = quarter
        self.quarterKey = "\(year)-T\(quarter)"
        self.valueHundredths = valueHundredths
        self.isUserEntered = isUserEntered
    }
}
