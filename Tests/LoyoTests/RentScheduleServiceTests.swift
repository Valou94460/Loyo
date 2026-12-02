import Foundation
import LoyoCore
import SwiftData
import Testing
@testable import Loyo

@MainActor
@Suite("Génération des échéances en base")
struct RentScheduleServiceTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Paris") ?? .current
        return calendar
    }()

    private func makeLease(in context: ModelContext, start: LocalDate) -> Lease {
        let lease = Lease(
            kind: .unfurnished,
            startDate: start.date(calendar: calendar),
            rent: Money(euros: 780),
            charges: Money(euros: 60),
            dueDay: 5
        )
        context.insert(lease)
        return lease
    }

    @Test func generatesMissingDuesOnlyOnce() throws {
        let container = try PersistenceController.makeInMemoryContainer()
        let context = container.mainContext
        let lease = makeLease(in: context, start: LocalDate(year: 2026, month: 1, day: 15))
        let service = RentScheduleService(context: context, calendar: calendar)

        let first = try service.refresh(through: MonthPeriod(year: 2026, month: 6))
        let second = try service.refresh(through: MonthPeriod(year: 2026, month: 6))
        let third = try service.refresh(through: MonthPeriod(year: 2026, month: 8))

        #expect(first == 6)
        #expect(second == 0)
        #expect(third == 2)
        let dues = (lease.dues ?? []).sorted { $0.periodKey < $1.periodKey }
        #expect(dues.count == 8)
        #expect(dues.first?.isProrated == true)
        #expect(dues.first?.totalDue == Money(euros: 460, cents: 64)) // 427,74 + 32,90
    }

    @Test func endedLeaseWithoutEndDateGeneratesNothing() throws {
        let container = try PersistenceController.makeInMemoryContainer()
        let context = container.mainContext
        let lease = makeLease(in: context, start: LocalDate(year: 2026, month: 1, day: 1))
        lease.status = .ended

        let created = try RentScheduleService(context: context, calendar: calendar)
            .refresh(through: MonthPeriod(year: 2026, month: 12))
        #expect(created == 0)
    }

    @Test func mergesDuplicatesKeepingPayments() throws {
        let container = try PersistenceController.makeInMemoryContainer()
        let context = container.mainContext
        let lease = makeLease(in: context, start: LocalDate(year: 2026, month: 3, day: 1))
        let service = RentScheduleService(context: context, calendar: calendar)
        try service.refresh(through: MonthPeriod(year: 2026, month: 3))

        // Doublon créé par un second appareil, qui porte le paiement.
        let scheduled = try #require(RentScheduleCalculator.due(for: MonthPeriod(year: 2026, month: 3), terms: lease.terms(calendar: calendar)))
        let duplicate = RentDue(scheduled: scheduled, calendar: calendar)
        context.insert(duplicate)
        duplicate.lease = lease
        let payment = Payment(amount: Money(euros: 840), date: Date(), method: .transfer)
        context.insert(payment)
        let allocation = Allocation(amount: Money(euros: 840))
        context.insert(allocation)
        allocation.payment = payment
        allocation.due = duplicate
        #expect(lease.dues?.count == 2)

        try service.refresh(through: MonthPeriod(year: 2026, month: 3))

        let remaining = try #require(lease.dues)
        #expect(remaining.count == 1)
        #expect(remaining.first?.paidAmount == Money(euros: 840))
    }

    #if DEBUG
    @Test func demoDataProducesTwelveMonthsOfHistory() throws {
        let container = try PersistenceController.makeInMemoryContainer()
        let context = container.mainContext
        let today = LocalDate(year: 2026, month: 12, day: 2)
        try DemoDataSeeder.seed(in: context, today: today, calendar: calendar)

        #expect(try context.fetchCount(FetchDescriptor<RentalProperty>()) == 2)
        #expect(try context.fetchCount(FetchDescriptor<Tenant>()) == 2)
        let dues = try context.fetch(FetchDescriptor<RentDue>())
        #expect(dues.count >= 24)
        let overdue = dues.filter { $0.remaining.isPositive && LocalDate($0.dueDate, calendar: calendar) < today }
        #expect(!overdue.isEmpty)
    }
    #endif
}
