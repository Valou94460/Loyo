import SwiftUI

extension View {
    /// Fond uni de l'app derrière un écran (listes et formulaires compris).
    func loyoScreenBackground() -> some View {
        scrollContentBackground(.hidden)
            .background { Color.loyoCanvas.ignoresSafeArea() }
    }
}
