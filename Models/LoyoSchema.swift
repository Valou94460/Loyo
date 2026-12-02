import SwiftData

/// Schéma versionné dès la v1 : une fois déployé sur CloudKit en production,
/// seules des évolutions additives sont possibles (nouvelles entités, nouveaux champs optionnels).
enum LoyoSchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }

    static var models: [any PersistentModel.Type] {
        [
            Landlord.self,
            RentalProperty.self,
            Tenant.self,
            Guarantor.self,
            Lease.self,
            RentDue.self,
            Payment.self,
            Allocation.self,
            RentRevision.self,
            ChargeSettlement.self,
            Reminder.self,
            Expense.self,
            Loan.self,
            Intervention.self,
            Attachment.self,
            RentalDocument.self,
            Inspection.self,
            InspectionRoom.self,
            InspectionItem.self,
            InventoryItem.self,
            IRLIndex.self,
        ]
    }
}

enum LoyoMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [LoyoSchemaV1.self]
    }

    static var stages: [MigrationStage] {
        []
    }
}
