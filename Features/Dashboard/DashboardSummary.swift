import Foundation
import LoyoCore

/// Indicateurs du tableau de bord, calculés à partir des échéances, dépenses et prêts.
@MainActor
struct DashboardSummary {
    struct MonthBar: Identifiable {
        let period: MonthPeriod
        let expected: Money
        let collected: Money
        var id: String { period.key }
    }

    let period: MonthPeriod
    let expected: Money
    let collected: Money
    let overdue: [RentDue]
    let overdueAmount: Money
    let upcoming: [RentDue]
    let monthExpenses: Money
    let monthLoanOutflow: Money
    let history: [MonthBar]

    var progress: Double {
        expected.isZero ? 0 : Double(collected.cents) / Double(expected.cents)
    }

    /// Encaissé du mois − dépenses du mois − mensualités de prêt.
    var cashFlow: Money { collected - monthExpenses - monthLoanOutflow }

    init(
        dues: [RentDue],
        expenses: [Expense],
        loans: [Loan],
        today: LocalDate,
        calendar: Calendar = .current,
        historyLength: Int = 6
    ) {
        let period = today.period
        self.period = period

        let byPeriod = Dictionary(grouping: dues, by: \.periodKey)
        let currentDues = byPeriod[period.key] ?? []
        expected = currentDues.map(\.totalDue).sum()
        collected = currentDues.map(\.paidAmount).sum()

        overdue = dues
            .filter { $0.remaining.isPositive && LocalDate($0.dueDate, calendar: calendar) < today }
            .sorted { $0.dueDate < $1.dueDate }
        overdueAmount = overdue.map(\.remaining).sum()

        let horizon = today.adding(days: 35)
        upcoming = dues
            .filter {
                let dueDay = LocalDate($0.dueDate, calendar: calendar)
                return dueDay >= today && dueDay <= horizon && $0.remaining.isPositive
            }
            .sorted { $0.dueDate < $1.dueDate }

        monthExpenses = expenses
            .filter { period.contains(LocalDate($0.date, calendar: calendar)) }
            .map(\.amount)
            .sum()
        monthLoanOutflow = loans
            .filter { $0.isRunning(on: today, calendar: calendar) }
            .map(\.monthlyOutflow)
            .sum()

        history = (0..<historyLength).reversed().map { offset in
            let month = period.adding(months: -offset)
            let monthDues = byPeriod[month.key] ?? []
            return MonthBar(
                period: month,
                expected: monthDues.map(\.totalDue).sum(),
                collected: monthDues.map(\.paidAmount).sum()
            )
        }
    }
}
