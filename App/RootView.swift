import SwiftData
import SwiftUI

enum AppTab: Hashable {
    case home, properties, finances, documents, settings
}

/// Racine : onglets principaux, ou écran d'erreur si la base ne peut pas s'ouvrir.
struct RootView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if let container = environment.container {
                MainTabView()
                    .modelContainer(container)
                    .id(environment.storeGeneration)
            } else {
                StoreUnavailableView(message: environment.startupErrorMessage)
            }
        }
        .fontDesign(.rounded)
        .tint(Color.loyoCoral)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                environment.refreshSchedules()
            }
        }
        .alert(
            "Une erreur est survenue",
            isPresented: Binding(
                get: { environment.presentedError != nil },
                set: { if !$0 { environment.presentedError = nil } }
            ),
            presenting: environment.presentedError
        ) { _ in
            Button("OK", role: .cancel) {}
        } message: { error in
            Text(error.message)
        }
    }
}

struct MainTabView: View {
    @State private var selection: AppTab = .home

    var body: some View {
        TabView(selection: $selection) {
            Tab("Accueil", systemImage: "house.fill", value: AppTab.home) {
                DashboardView()
            }
            Tab("Biens", systemImage: "building.2.fill", value: AppTab.properties) {
                PropertiesView()
            }
            Tab("Finances", systemImage: "eurosign.circle.fill", value: AppTab.finances) {
                FinancesView()
            }
            Tab("Documents", systemImage: "doc.text.fill", value: AppTab.documents) {
                DocumentsView()
            }
            Tab("Réglages", systemImage: "gearshape.fill", value: AppTab.settings) {
                SettingsView()
            }
        }
        .tabViewStyle(.sidebarAdaptable)
    }
}

private struct StoreUnavailableView: View {
    let message: String?

    var body: some View {
        ContentUnavailableView {
            Label("Données indisponibles", systemImage: "externaldrive.badge.exclamationmark")
        } description: {
            Text(message ?? String(localized: "Impossible d'ouvrir vos données."))
        }
        .loyoScreenBackground()
    }
}
