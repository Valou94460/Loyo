import SwiftData
import SwiftUI

/// Onglet « Réglages ». Les sections profil, sécurité, publicité et export arrivent aux étapes suivantes.
struct SettingsView: View {
    @Environment(AppEnvironment.self) private var environment

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 14) {
                        IconTile(systemImage: environment.syncState.symbol, gradient: syncGradient, size: 44)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Synchronisation")
                                .font(.headline)
                            Text(environment.syncState.label)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                    .accessibilityElement(children: .combine)
                } footer: {
                    Text("Vos données restent sur vos appareils et dans votre iCloud privé. Aucun serveur tiers ne les reçoit.")
                }

                #if DEBUG
                Section {
                    Toggle(isOn: Binding(
                        get: { environment.isDemoMode },
                        set: { environment.setDemoMode($0) }
                    )) {
                        Label("Mode démo", systemImage: "theatermasks")
                    }
                    if environment.isDemoMode {
                        Button {
                            environment.resetDemoData()
                        } label: {
                            Label("Réinitialiser les données de démo", systemImage: "arrow.counterclockwise")
                        }
                    }
                } header: {
                    Text("Développement")
                } footer: {
                    Text("2 biens, 2 locataires et 12 mois d'historique, dans une base locale séparée jamais envoyée sur iCloud.")
                }
                #endif

                Section("À propos") {
                    LabeledContent("Version", value: Bundle.main.appVersion)
                    Text("Les modèles de documents ne remplacent pas un conseil juridique, et les calculs fiscaux sont une aide qui ne remplace pas un conseil fiscal. Montants et seuils à vérifier chaque année.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .loyoScreenBackground()
            .navigationTitle("Réglages")
        }
    }

    private var syncGradient: LinearGradient {
        environment.syncState.isHealthy
            ? LoyoGradient.property(.commercial)
            : LoyoGradient.expense(.loanCosts)
    }
}

extension Bundle {
    /// « 1.0.0 (1) ».
    var appVersion: String {
        let version = infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
        let build = infoDictionary?["CFBundleVersion"] as? String ?? "—"
        return "\(version) (\(build))"
    }
}

#Preview {
    SettingsView()
        .previewEnvironment()
}
