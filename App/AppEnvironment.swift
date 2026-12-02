import Foundation
import LoyoCore
import Observation
import SwiftData

/// État global de l'application : base de données active, état de la synchronisation, erreurs à afficher.
@MainActor
@Observable
final class AppEnvironment {
    private(set) var container: ModelContainer?
    private(set) var syncState: SyncState = .inMemory
    private(set) var storeMode: StoreMode
    /// Change à chaque remplacement de base pour reconstruire l'interface.
    private(set) var storeGeneration = UUID()
    private(set) var startupErrorMessage: String?
    var presentedError: UserFacingError?

    init(mode: StoreMode? = nil) {
        let initialMode = mode ?? Self.launchMode()
        storeMode = initialMode
        openStore(mode: initialMode)
    }

    var isDemoMode: Bool { storeMode == .demo }

    /// Bascule entre la base réelle et la base de démonstration (Debug uniquement).
    func setDemoMode(_ enabled: Bool) {
        #if DEBUG
        let mode: StoreMode = enabled ? .demo : .iCloud
        guard mode != storeMode else { return }
        UserDefaults.standard.set(enabled, forKey: Self.demoModeKey)
        storeMode = mode
        openStore(mode: mode)
        #endif
    }

    /// Recrée entièrement les données de démonstration.
    func resetDemoData() {
        #if DEBUG
        guard isDemoMode, let context = container?.mainContext else { return }
        do {
            try DemoDataSeeder.reset(in: context)
            try RentScheduleService(context: context).refreshForToday()
            storeGeneration = UUID()
        } catch {
            present(error)
        }
        #endif
    }

    /// Génère les échéances manquantes (au lancement et au retour au premier plan).
    func refreshSchedules() {
        guard let context = container?.mainContext else { return }
        do {
            try RentScheduleService(context: context).refreshForToday()
        } catch {
            present(error)
        }
    }

    func present(_ error: Error) {
        presentedError = UserFacingError(error)
    }

    // MARK: - Privé

    private static let demoModeKey = "debug.demoMode"

    private static func launchMode() -> StoreMode {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-inMemory") { return .inMemory }
        if ProcessInfo.processInfo.arguments.contains("-demo") { return .demo }
        if UserDefaults.standard.bool(forKey: demoModeKey) { return .demo }
        #endif
        return .iCloud
    }

    private func openStore(mode: StoreMode) {
        do {
            let (container, state) = try PersistenceController.makeContainer(for: mode)
            self.container = container
            self.syncState = state
            self.startupErrorMessage = nil
            #if DEBUG
            if mode == .demo || mode == .inMemory {
                try DemoDataSeeder.seedIfEmpty(in: container.mainContext)
            }
            #endif
            try RentScheduleService(context: container.mainContext).refreshForToday()
        } catch {
            if container == nil {
                startupErrorMessage = UserFacingError(error).message
            } else {
                present(error)
            }
        }
        storeGeneration = UUID()
    }
}

/// Erreur présentable à l'utilisateur, en français clair.
struct UserFacingError: Identifiable {
    let id = UUID()
    let message: String

    init(_ error: Error) {
        if let localized = error as? LocalizedError, let description = localized.errorDescription {
            message = description
        } else {
            message = String(localized: "Une erreur inattendue est survenue. Réessayez dans un instant.")
        }
    }
}
