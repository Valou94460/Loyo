import Foundation
import SwiftData

/// Mode de stockage de la base.
enum StoreMode: Equatable {
    /// Base de l'utilisateur, synchronisée avec sa base CloudKit privée.
    case iCloud
    /// Base de démonstration locale, jamais synchronisée (Debug uniquement).
    case demo
    /// Base en mémoire (tests, aperçus SwiftUI).
    case inMemory
}

/// État de la synchronisation affiché dans les réglages.
enum SyncState: Equatable {
    case iCloud
    case iCloudAccountMissing
    case localOnly(reason: String)
    case demo
    case inMemory

    var label: String {
        switch self {
        case .iCloud: String(localized: "Synchronisé avec iCloud")
        case .iCloudAccountMissing: String(localized: "Connectez-vous à iCloud pour synchroniser vos appareils")
        case .localOnly: String(localized: "Données enregistrées sur cet appareil uniquement")
        case .demo: String(localized: "Mode démo : données fictives, non synchronisées")
        case .inMemory: String(localized: "Données temporaires")
        }
    }

    var symbol: String {
        switch self {
        case .iCloud: "checkmark.icloud"
        case .iCloudAccountMissing: "person.crop.circle.badge.exclamationmark"
        case .localOnly: "icloud.slash"
        case .demo: "theatermasks"
        case .inMemory: "memorychip"
        }
    }

    var isHealthy: Bool {
        switch self {
        case .iCloud, .demo, .inMemory: true
        case .iCloudAccountMissing, .localOnly: false
        }
    }
}

enum PersistenceError: LocalizedError {
    case storeUnavailable(underlying: Error)

    var errorDescription: String? {
        switch self {
        case .storeUnavailable:
            String(localized: "Impossible d'ouvrir vos données. Redémarrez l'application ; si le problème persiste, vérifiez l'espace disponible sur l'appareil.")
        }
    }
}

enum PersistenceController {
    static var schema: Schema { Schema(versionedSchema: LoyoSchemaV1.self) }

    /// Crée le conteneur pour le mode demandé.
    /// En mode iCloud, si CloudKit est indisponible (entitlements absents, compte non configuré),
    /// la base s'ouvre en local pour que l'app reste utilisable.
    static func makeContainer(for mode: StoreMode) throws -> (ModelContainer, SyncState) {
        switch mode {
        case .iCloud:
            let accountAvailable = FileManager.default.ubiquityIdentityToken != nil
            do {
                let configuration = ModelConfiguration(
                    "Loyo",
                    schema: schema,
                    groupContainer: .none,
                    cloudKitDatabase: .automatic
                )
                let container = try ModelContainer(
                    for: schema,
                    migrationPlan: LoyoMigrationPlan.self,
                    configurations: [configuration]
                )
                return (container, accountAvailable ? .iCloud : .iCloudAccountMissing)
            } catch {
                let configuration = ModelConfiguration(
                    "Loyo",
                    schema: schema,
                    groupContainer: .none,
                    cloudKitDatabase: .none
                )
                do {
                    let container = try ModelContainer(
                        for: schema,
                        migrationPlan: LoyoMigrationPlan.self,
                        configurations: [configuration]
                    )
                    return (container, .localOnly(reason: error.localizedDescription))
                } catch {
                    throw PersistenceError.storeUnavailable(underlying: error)
                }
            }

        case .demo:
            let configuration = ModelConfiguration(
                "LoyoDemo",
                schema: schema,
                groupContainer: .none,
                cloudKitDatabase: .none
            )
            do {
                let container = try ModelContainer(
                    for: schema,
                    migrationPlan: LoyoMigrationPlan.self,
                    configurations: [configuration]
                )
                return (container, .demo)
            } catch {
                throw PersistenceError.storeUnavailable(underlying: error)
            }

        case .inMemory:
            return (try makeInMemoryContainer(), .inMemory)
        }
    }

    static func makeInMemoryContainer() throws -> ModelContainer {
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: true,
            groupContainer: .none,
            cloudKitDatabase: .none
        )
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            throw PersistenceError.storeUnavailable(underlying: error)
        }
    }
}
