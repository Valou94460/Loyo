import Testing
@testable import LoyoCore

@Suite("Génération des échéances et prorata")
struct RentScheduleTests {
    private func terms(
        start: LocalDate,
        end: LocalDate? = nil,
        rent: Int = 780,
        charges: Int = 60,
        dueDay: Int = 5,
        timing: PaymentTiming = .inAdvance
    ) -> LeaseTerms {
        LeaseTerms(
            startDate: start,
            endDate: end,
            monthlyRent: Money(euros: rent),
            monthlyCharges: Money(euros: charges),
            dueDay: dueDay,
            timing: timing
        )
    }

    @Test func fullMonthsFromFirstOfMonth() {
        let schedule = RentScheduleCalculator.schedule(
            for: terms(start: LocalDate(year: 2026, month: 1, day: 1)),
            through: MonthPeriod(year: 2026, month: 12)
        )
        #expect(schedule.count == 12)
        #expect(schedule.allSatisfy { !$0.isProrated && $0.total == Money(euros: 840) })
        #expect(schedule.first?.dueDate == LocalDate(year: 2026, month: 1, day: 5))
        #expect(schedule.last?.period.key == "2026-12")
    }

    @Test func firstMonthIsProratedByActualDays() throws {
        // Entrée le 15/01 : 17 jours sur 31.
        let schedule = RentScheduleCalculator.schedule(
            for: terms(start: LocalDate(year: 2026, month: 1, day: 15)),
            through: MonthPeriod(year: 2026, month: 2)
        )
        let first = try #require(schedule.first)
        #expect(first.isProrated)
        #expect(first.occupiedDays == 17)
        #expect(first.rent == Money(euros: 427, cents: 74))   // 780 × 17/31
        #expect(first.charges == Money(euros: 32, cents: 90)) // 60 × 17/31 = 32,903…
        // Entrée après le jour d'échéance : exigible à l'entrée.
        #expect(first.dueDate == LocalDate(year: 2026, month: 1, day: 15))
        #expect(schedule[1].isProrated == false)
        #expect(schedule[1].dueDate == LocalDate(year: 2026, month: 2, day: 5))
    }

    @Test func lastMonthIsProratedAndScheduleStopsAtEndDate() throws {
        // Départ le 10/02/2026 (inclus) : 10 jours sur 28.
        let schedule = RentScheduleCalculator.schedule(
            for: terms(start: LocalDate(year: 2025, month: 12, day: 1), end: LocalDate(year: 2026, month: 2, day: 10)),
            through: MonthPeriod(year: 2026, month: 6)
        )
        #expect(schedule.map(\.period.key) == ["2025-12", "2026-01", "2026-02"])
        let last = try #require(schedule.last)
        #expect(last.isProrated)
        #expect(last.occupiedDays == 10)
        #expect(last.rent == Money(euros: 278, cents: 57)) // 780 × 10/28 = 278,571…
        #expect(last.coverageEnd == LocalDate(year: 2026, month: 2, day: 10))
    }

    @Test func entryAndExitInSameMonth() throws {
        let schedule = RentScheduleCalculator.schedule(
            for: terms(start: LocalDate(year: 2026, month: 4, day: 11), end: LocalDate(year: 2026, month: 4, day: 20)),
            through: MonthPeriod(year: 2026, month: 12)
        )
        let only = try #require(schedule.first)
        #expect(schedule.count == 1)
        #expect(only.occupiedDays == 10)
        #expect(only.rent == Money(euros: 260)) // 780 × 10/30
    }

    @Test func leapFebruaryUsesTwentyNineDays() throws {
        let due = try #require(RentScheduleCalculator.due(
            for: MonthPeriod(year: 2028, month: 2),
            terms: terms(start: LocalDate(year: 2028, month: 2, day: 15), rent: 580, charges: 0)
        ))
        #expect(due.occupiedDays == 15)
        #expect(due.rent == Money(euros: 300)) // 580 × 15/29
    }

    @Test func dueDayIsClampedForShortMonths() throws {
        let schedule = RentScheduleCalculator.schedule(
            for: terms(start: LocalDate(year: 2026, month: 1, day: 1), dueDay: 31),
            through: MonthPeriod(year: 2026, month: 4)
        )
        #expect(schedule.map(\.dueDate.day) == [31, 28, 31, 30])
    }

    @Test func arrearsAreDueTheFollowingMonth() {
        let schedule = RentScheduleCalculator.schedule(
            for: terms(start: LocalDate(year: 2026, month: 11, day: 1), dueDay: 5, timing: .inArrears),
            through: MonthPeriod(year: 2026, month: 12)
        )
        #expect(schedule.map(\.dueDate) == [
            LocalDate(year: 2026, month: 12, day: 5),
            LocalDate(year: 2027, month: 1, day: 5),
        ])
    }

    @Test func nothingBeforeStartOrForInvertedDates() {
        #expect(RentScheduleCalculator.schedule(
            for: terms(start: LocalDate(year: 2027, month: 1, day: 1)),
            through: MonthPeriod(year: 2026, month: 12)
        ).isEmpty)
        #expect(RentScheduleCalculator.schedule(
            for: terms(start: LocalDate(year: 2026, month: 5, day: 1), end: LocalDate(year: 2026, month: 4, day: 1)),
            through: MonthPeriod(year: 2026, month: 12)
        ).isEmpty)
    }
}

@Suite("Statut des échéances")
struct DueStatusTests {
    private let due = LocalDate(year: 2026, month: 12, day: 5)
    private let total = Money(euros: 840)

    private func status(paid: Int, today: LocalDate, declared: Bool = false) -> DueStatus {
        DueStatusResolver.status(total: total, paid: Money(euros: paid), dueDate: due, today: today, declaredUnpaid: declared)
    }

    @Test func statuses() {
        #expect(status(paid: 0, today: due) == .upcoming)
        #expect(status(paid: 0, today: due.adding(days: -10)) == .upcoming)
        #expect(status(paid: 840, today: due.adding(days: 90)) == .paid)
        #expect(status(paid: 900, today: due) == .paid)
        #expect(status(paid: 400, today: due.adding(days: -1)) == .partial)
        #expect(status(paid: 400, today: due.adding(days: 10)) == .partial)
        #expect(status(paid: 0, today: due.adding(days: 1)) == .late)
        #expect(status(paid: 0, today: due.adding(days: 30)) == .late)
        #expect(status(paid: 0, today: due.adding(days: 31)) == .unpaid)
        #expect(status(paid: 400, today: due.adding(days: 31)) == .unpaid)
        #expect(status(paid: 0, today: due, declared: true) == .unpaid)
    }

    @Test func zeroAmountIsAlwaysPaid() {
        #expect(DueStatusResolver.status(total: .zero, paid: .zero, dueDate: due, today: due.adding(days: 60)) == .paid)
    }
}

@Suite("Imputation des paiements")
struct AllocationTests {
    @Test func fillsOldestFirstAndKeepsOverpayment() {
        let balances = [
            OpenBalance(id: "oct", remaining: Money(euros: 140)),
            OpenBalance(id: "nov", remaining: Money(euros: 840)),
            OpenBalance(id: "dec", remaining: Money(euros: 840)),
        ]
        let result = AllocationEngine.allocate(Money(euros: 1_000), to: balances)
        #expect(result.lines == [
            AllocationLine(id: "oct", amount: Money(euros: 140)),
            AllocationLine(id: "nov", amount: Money(euros: 840)),
            AllocationLine(id: "dec", amount: Money(euros: 20)),
        ])
        #expect(result.unallocated == .zero)

        let overpaid = AllocationEngine.allocate(Money(euros: 200), to: [balances[0]])
        #expect(overpaid.unallocated == Money(euros: 60))
    }

    @Test func skipsSettledBalances() {
        let result = AllocationEngine.allocate(
            Money(euros: 100),
            to: [OpenBalance(id: 1, remaining: .zero), OpenBalance(id: 2, remaining: Money(euros: 50))]
        )
        #expect(result.lines == [AllocationLine(id: 2, amount: Money(euros: 50))])
        #expect(result.unallocated == Money(euros: 50))
    }
}
