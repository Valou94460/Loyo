import Charts
import LoyoCore
import SwiftData
import SwiftUI

struct DashboardView: View {
    @Query(sort: \RentDue.dueDate) private var dues: [RentDue]
    @Query private var expenses: [Expense]
    @Query private var loans: [Loan]
    @Query(filter: #Predicate<RentalProperty> { !$0.isArchived }) private var properties: [RentalProperty]

    var body: some View {
        let today = LocalDate.today()
        let summary = DashboardSummary(dues: dues, expenses: expenses, loans: loans, today: today)

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    MonthHeroCard(summary: summary, propertyCount: properties.count)

                    HStack(spacing: 12) {
                        MetricTile(
                            title: "Impayés",
                            value: summary.overdueAmount.formattedRounded,
                            caption: overdueCaption(summary.overdue.count),
                            systemImage: "exclamationmark.triangle.fill",
                            tint: summary.overdue.isEmpty ? .loyoPaid : .loyoUnpaid
                        )
                        MetricTile(
                            title: "Cash-flow du mois",
                            value: summary.cashFlow.formattedRounded,
                            caption: String(localized: "Après dépenses et prêts"),
                            systemImage: "arrow.up.arrow.down",
                            tint: summary.cashFlow.isNegative ? .loyoLate : .loyoTeal
                        )
                    }

                    if !summary.overdue.isEmpty {
                        SectionHeader(title: "À surveiller", systemImage: "bell.badge.fill")
                        VStack(spacing: 10) {
                            ForEach(summary.overdue.prefix(4)) { due in
                                DueCardRow(due: due, today: today)
                            }
                        }
                    }

                    SectionHeader(title: "Prochaines échéances", systemImage: "calendar")
                    if summary.upcoming.isEmpty {
                        Text("Aucune échéance dans les 5 prochaines semaines.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .glassCard()
                    } else {
                        VStack(spacing: 10) {
                            ForEach(summary.upcoming.prefix(5)) { due in
                                DueCardRow(due: due, today: today)
                            }
                        }
                    }

                    SectionHeader(title: "Encaissements", systemImage: "chart.bar.fill")
                    CollectionChart(history: summary.history)
                        .glassCard()
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
            .loyoScreenBackground()
            .navigationTitle("Accueil")
        }
    }

    private func overdueCaption(_ count: Int) -> String {
        switch count {
        case 0: String(localized: "Tout est à jour")
        case 1: String(localized: "1 échéance")
        default: String(localized: "\(count) échéances")
        }
    }
}

/// Carte principale : encaissé vs attendu du mois, sur dégradé vif.
private struct MonthHeroCard: View {
    let summary: DashboardSummary
    let propertyCount: Int

    var body: some View {
        GradientCard(gradient: LoyoGradient.sunset, watermark: "house.fill") {
            HStack(alignment: .center, spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(summary.period.title)
                        .font(.subheadline.weight(.semibold))
                        .opacity(0.85)
                    Text(summary.collected.formattedRounded)
                        .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                    Text("encaissés sur \(summary.expected.formattedRounded) attendus")
                        .font(.footnote.weight(.medium))
                        .opacity(0.9)
                    HStack(spacing: 6) {
                        Chip(text: propertyCount == 1 ? "1 bien" : "\(propertyCount) biens", systemImage: "building.2")
                        if summary.overdue.isEmpty {
                            Chip(text: "À jour", systemImage: "checkmark.seal.fill")
                        }
                    }
                    .padding(.top, 4)
                }
                Spacer(minLength: 0)
                ZStack {
                    ProgressRing(progress: summary.progress, lineWidth: 11)
                    Text("\(Int((min(summary.progress, 1) * 100).rounded())) %")
                        .font(.system(.headline, design: .rounded, weight: .bold))
                        .monospacedDigit()
                }
                .frame(width: 92, height: 92)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(summary.period.title) : \(summary.collected.formatted) encaissés sur \(summary.expected.formatted) attendus")
    }
}

private struct MetricTile: View {
    let title: LocalizedStringKey
    let value: String
    let caption: String
    let systemImage: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: systemImage)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(tint.gradient, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(.title2, design: .rounded, weight: .bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(caption)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .glassCard(cornerRadius: 22, padding: 14)
        .accessibilityElement(children: .combine)
    }
}

/// Ligne d'échéance en carte (utilisée sur l'accueil).
struct DueCardRow: View {
    let due: RentDue
    let today: LocalDate

    var body: some View {
        let status = due.status(today: today)
        HStack(spacing: 12) {
            InitialsAvatar(initials: due.lease?.tenants?.first?.initials ?? "?", size: 42)
            VStack(alignment: .leading, spacing: 3) {
                Text(due.lease?.tenantNames ?? String(localized: "Sans locataire"))
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Text("\(due.lease?.property?.name ?? "") · \(due.dueDate.frenchShort)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 4) {
                Text(due.remaining.formatted)
                    .font(.system(.subheadline, design: .rounded, weight: .bold))
                    .monospacedDigit()
                StatusPill(status: status.display)
            }
        }
        .glassCard(cornerRadius: 20, padding: 12)
        .accessibilityElement(children: .combine)
    }
}

/// Graphique attendu vs encaissé sur les derniers mois.
private struct CollectionChart: View {
    let history: [DashboardSummary.MonthBar]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                legend(color: .loyoUpcoming.opacity(0.35), text: "Attendu")
                legend(color: .loyoCoral, text: "Encaissé")
            }
            .font(.caption)

            Chart(history) { bar in
                BarMark(
                    x: .value("Mois", bar.period.shortMonth),
                    y: .value("Attendu", bar.expected.euros),
                    width: .ratio(0.62),
                    stacking: .unstacked
                )
                .foregroundStyle(Color.loyoUpcoming.opacity(0.28))
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

                BarMark(
                    x: .value("Mois", bar.period.shortMonth),
                    y: .value("Encaissé", bar.collected.euros),
                    width: .ratio(0.62),
                    stacking: .unstacked
                )
                .foregroundStyle(LoyoGradient.sunset)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            }
            .chartYAxis {
                AxisMarks(position: .leading) { value in
                    AxisGridLine().foregroundStyle(.secondary.opacity(0.25))
                    AxisValueLabel {
                        if let euros = value.as(Double.self) {
                            Text("\(Int(euros)) €")
                        }
                    }
                }
            }
            .frame(height: 180)
            .accessibilityLabel("Loyers attendus et encaissés sur les derniers mois")
        }
    }

    private func legend(color: Color, text: LocalizedStringKey) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 9, height: 9)
            Text(text).foregroundStyle(.secondary)
        }
    }
}

extension DueStatus {
    var display: DueStatusDisplay {
        DueStatusDisplay(label: label, symbol: symbol, tint: tint)
    }
}

#Preview {
    DashboardView()
        .previewEnvironment()
}
