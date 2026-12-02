import LoyoCore
import SwiftData
import SwiftUI

/// Onglet « Finances » : échéances, paiements, dépenses et bilan fiscal.
struct FinancesView: View {
    enum Segment: String, CaseIterable, Identifiable {
        case dues, payments, expenses, taxes
        var id: String { rawValue }
        var title: LocalizedStringKey {
            switch self {
            case .dues: "Échéances"
            case .payments: "Paiements"
            case .expenses: "Dépenses"
            case .taxes: "Bilan"
            }
        }
    }

    @State private var segment: Segment = .dues

    var body: some View {
        NavigationStack {
            Group {
                switch segment {
                case .dues: DuesList()
                case .payments: PaymentsList()
                case .expenses: ExpensesList()
                case .taxes: TaxSummaryPlaceholder()
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                Picker("Affichage", selection: $segment) {
                    ForEach(Segment.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial)
            }
            .loyoScreenBackground()
            .navigationTitle("Finances")
        }
    }
}

/// Fond de ligne « verre » pour les listes.
struct GlassRowBackground: View {
    var body: some View {
        Rectangle().fill(.ultraThinMaterial)
    }
}

// MARK: - Échéances

private struct DuesList: View {
    @Query(sort: \RentDue.dueDate, order: .reverse) private var dues: [RentDue]

    var body: some View {
        let today = LocalDate.today()
        let groups = Dictionary(grouping: dues, by: \.periodKey)
            .sorted { $0.key > $1.key }

        if dues.isEmpty {
            ContentUnavailableView(
                "Aucune échéance",
                systemImage: "calendar.badge.clock",
                description: Text("Les échéances sont créées automatiquement à partir de vos baux.")
            )
        } else {
            List {
                ForEach(groups, id: \.key) { group in
                    Section {
                        ForEach(group.value) { due in
                            DueListRow(due: due, today: today)
                                .listRowBackground(GlassRowBackground())
                        }
                    } header: {
                        MonthHeader(key: group.key, dues: group.value)
                    }
                }
            }
            .listStyle(.insetGrouped)
        }
    }
}

private struct MonthHeader: View {
    let key: String
    let dues: [RentDue]

    var body: some View {
        let collected = dues.map(\.paidAmount).sum()
        let expected = dues.map(\.totalDue).sum()
        HStack {
            Text(MonthPeriod(key: key)?.title ?? key)
                .font(.headline)
                .foregroundStyle(.primary)
            Spacer()
            Text("\(collected.formattedRounded) / \(expected.formattedRounded)")
                .font(.caption.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(collected >= expected ? Color.loyoPaid : .secondary)
        }
        .textCase(nil)
    }
}

private struct DueListRow: View {
    let due: RentDue
    let today: LocalDate

    var body: some View {
        let status = due.status(today: today)
        HStack(spacing: 12) {
            Capsule()
                .fill(status.tint.gradient)
                .frame(width: 4)
                .padding(.vertical, 2)
            VStack(alignment: .leading, spacing: 3) {
                Text(due.lease?.tenantNames ?? String(localized: "Sans locataire"))
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                HStack(spacing: 4) {
                    Text(due.lease?.property?.name ?? "")
                    Text("·")
                    Text("échéance le \(due.dueDate.frenchShort)")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                if due.isProrated {
                    Label("Prorata du \(due.periodStart.frenchShort) au \(due.periodEnd.frenchShort)", systemImage: "scissors")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 4) {
                Text(due.totalDue.formatted)
                    .font(.system(.subheadline, design: .rounded, weight: .bold))
                    .monospacedDigit()
                StatusPill(status: status.display)
                if status == .partial || (status == .unpaid && due.paidAmount.isPositive) {
                    Text("reste \(due.remaining.formatted)")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(status.tint)
                }
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Paiements

private struct PaymentsList: View {
    @Query(sort: \Payment.date, order: .reverse) private var payments: [Payment]

    var body: some View {
        if payments.isEmpty {
            ContentUnavailableView(
                "Aucun paiement",
                systemImage: "eurosign.circle",
                description: Text("Les paiements saisis apparaîtront ici.")
            )
        } else {
            List(payments) { payment in
                HStack(spacing: 12) {
                    IconTile(systemImage: payment.method.symbol, gradient: LoyoGradient.property(.commercial), size: 38)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(payment.lease?.tenantNames ?? String(localized: "Paiement"))
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                        Text("\(payment.method.label) · \(payment.date.frenchShort)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("+\(payment.amount.formatted)")
                        .font(.system(.subheadline, design: .rounded, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(Color.loyoPaid)
                }
                .accessibilityElement(children: .combine)
                .listRowBackground(GlassRowBackground())
            }
            .listStyle(.insetGrouped)
        }
    }
}

// MARK: - Dépenses

private struct ExpensesList: View {
    @Query(sort: \Expense.date, order: .reverse) private var expenses: [Expense]

    var body: some View {
        if expenses.isEmpty {
            ContentUnavailableView(
                "Aucune dépense",
                systemImage: "cart",
                description: Text("Taxe foncière, assurance, travaux : tout ce qui servira à votre déclaration.")
            )
        } else {
            List(expenses) { expense in
                HStack(spacing: 12) {
                    IconTile(systemImage: expense.category.symbol, gradient: LoyoGradient.expense(expense.category), size: 38)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(expense.label)
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                        Text("\(expense.property?.name ?? "") · \(expense.date.frenchShort)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        if let line = expense.category.form2044Line {
                            Text("2044 · ligne \(line)")
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(.secondary)
                        } else if expense.isRecoverable {
                            Text("Récupérable sur le locataire")
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(Color.loyoTeal)
                        }
                    }
                    Spacer()
                    Text("-\(expense.amount.formatted)")
                        .font(.system(.subheadline, design: .rounded, weight: .bold))
                        .monospacedDigit()
                }
                .accessibilityElement(children: .combine)
                .listRowBackground(GlassRowBackground())
            }
            .listStyle(.insetGrouped)
        }
    }
}

// MARK: - Bilan

private struct TaxSummaryPlaceholder: View {
    var body: some View {
        ScrollView {
            GradientCard(gradient: LoyoGradient.property(.building), watermark: "doc.text.magnifyingglass") {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Bilan fiscal")
                        .font(.title2.weight(.bold))
                    Text("Journal des recettes et dépenses, aide à la déclaration 2044, comparateur micro-foncier / réel et récapitulatif LMNP.")
                        .font(.subheadline)
                        .opacity(0.9)
                    Chip(text: String(localized: "Bientôt disponible"), systemImage: "sparkles")
                }
            }
            .padding(16)
        }
    }
}

#Preview {
    FinancesView()
        .previewEnvironment()
}
