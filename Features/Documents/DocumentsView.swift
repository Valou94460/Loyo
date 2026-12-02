import LoyoCore
import SwiftData
import SwiftUI

/// Onglet « Documents » : bibliothèque des documents classés, avec suivi des expirations.
struct DocumentsView: View {
    @Query(sort: \RentalDocument.date, order: .reverse) private var documents: [RentalDocument]

    var body: some View {
        NavigationStack {
            Group {
                if documents.isEmpty {
                    ContentUnavailableView(
                        "Aucun document",
                        systemImage: "doc.on.doc",
                        description: Text("Baux, quittances, diagnostics et attestations seront rangés ici.")
                    )
                } else {
                    List(documents) { document in
                        DocumentRow(document: document)
                            .listRowBackground(GlassRowBackground())
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .loyoScreenBackground()
            .navigationTitle("Documents")
        }
    }
}

private struct DocumentRow: View {
    let document: RentalDocument

    var body: some View {
        HStack(spacing: 12) {
            IconTile(systemImage: document.kind.symbol, gradient: LoyoGradient.property(.apartment), size: 40)
            VStack(alignment: .leading, spacing: 3) {
                Text(document.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2)
                Text("\(document.kind.label) · \(document.date.frenchShort)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let expiry = document.expiryDate {
                    ExpiryLabel(expiry: expiry)
                }
            }
            Spacer(minLength: 8)
            if document.isSigned {
                Image(systemName: "signature")
                    .foregroundStyle(Color.loyoPaid)
                    .accessibilityLabel("Signé")
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}

private struct ExpiryLabel: View {
    let expiry: Date

    var body: some View {
        let daysLeft = LocalDate(expiry).days(since: .today())
        let tint: Color = daysLeft < 0 ? .loyoUnpaid : (daysLeft <= 30 ? .loyoPartial : .secondary)
        Label {
            if daysLeft < 0 {
                Text("Expiré le \(expiry.frenchShort)")
            } else if daysLeft <= 30 {
                Text("Expire dans \(daysLeft) j")
            } else {
                Text("Valide jusqu'au \(expiry.frenchShort)")
            }
        } icon: {
            Image(systemName: daysLeft <= 30 ? "exclamationmark.triangle.fill" : "checkmark.shield")
        }
        .font(.caption2.weight(.medium))
        .foregroundStyle(tint)
    }
}

#Preview {
    DocumentsView()
        .previewEnvironment()
}
