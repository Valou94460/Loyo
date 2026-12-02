import SwiftData
import SwiftUI

extension View {
    /// Environnement d'aperçu : base en mémoire, remplie avec les données de démo en Debug.
    @MainActor
    func previewEnvironment() -> some View {
        let environment = AppEnvironment(mode: .inMemory)
        return Group {
            if let container = environment.container {
                self.modelContainer(container)
            } else {
                self
            }
        }
        .environment(environment)
        .fontDesign(.rounded)
        .tint(Color.loyoCoral)
    }
}
