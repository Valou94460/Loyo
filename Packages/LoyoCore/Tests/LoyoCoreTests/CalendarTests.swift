import Foundation
import Testing
@testable import LoyoCore

@Suite("Dates civiles et périodes")
struct CalendarTests {
    @Test func ordinalRoundTrip() {
        #expect(LocalDate(year: 1970, month: 1, day: 1).ordinal == 0)
        #expect(LocalDate(year: 2000, month: 3, day: 1).ordinal == 11_017)
        for ordinal in stride(from: -50_000, through: 50_000, by: 37) {
            #expect(LocalDate(ordinal: ordinal).ordinal == ordinal)
        }
    }

    @Test func clampsInvalidDays() {
        #expect(LocalDate(year: 2026, month: 2, day: 31) == LocalDate(year: 2026, month: 2, day: 28))
        #expect(LocalDate(year: 2028, month: 2, day: 30).day == 29)
        #expect(LocalDate(year: 2026, month: 13, day: 1).month == 12)
    }

    @Test func leapYears() {
        #expect(LocalDate.isLeapYear(2024))
        #expect(LocalDate.isLeapYear(2000))
        #expect(!LocalDate.isLeapYear(1900))
        #expect(!LocalDate.isLeapYear(2026))
    }

    @Test func addingMonthsClampsToEndOfMonth() {
        let jan31 = LocalDate(year: 2026, month: 1, day: 31)
        #expect(jan31.adding(months: 1) == LocalDate(year: 2026, month: 2, day: 28))
        #expect(jan31.adding(months: -2) == LocalDate(year: 2025, month: 11, day: 30))
        #expect(LocalDate(year: 2024, month: 2, day: 29).adding(years: 1) == LocalDate(year: 2025, month: 2, day: 28))
    }

    @Test func dayDifference() {
        let a = LocalDate(year: 2026, month: 12, day: 2)
        #expect(a.adding(days: 30) == LocalDate(year: 2027, month: 1, day: 1))
        #expect(LocalDate(year: 2027, month: 1, day: 1).days(since: a) == 30)
    }

    @Test func monthPeriodNormalizationAndKeys() {
        #expect(MonthPeriod(year: 2026, month: 13) == MonthPeriod(year: 2027, month: 1))
        #expect(MonthPeriod(year: 2026, month: 0) == MonthPeriod(year: 2025, month: 12))
        #expect(MonthPeriod(year: 2026, month: -12) == MonthPeriod(year: 2024, month: 12))
        #expect(MonthPeriod(year: 2026, month: 3).key == "2026-03")
        #expect(MonthPeriod(key: "2026-11") == MonthPeriod(year: 2026, month: 11))
        #expect(MonthPeriod(key: "2026-13") == nil)
        #expect(MonthPeriod(key: "novembre") == nil)
    }

    @Test func monthRange() {
        let range = MonthPeriod.range(from: MonthPeriod(year: 2025, month: 11), through: MonthPeriod(year: 2026, month: 2))
        #expect(range.map(\.key) == ["2025-11", "2025-12", "2026-01", "2026-02"])
        #expect(MonthPeriod.range(from: MonthPeriod(year: 2026, month: 2), through: MonthPeriod(year: 2026, month: 1)).isEmpty)
    }

    @Test func frenchDateLabels() {
        let date = LocalDate(year: 2026, month: 8, day: 1)
        #expect(date.description == "01/08/2026")
        #expect(FrenchFormat.longDate(date) == "1er août 2026")
        #expect(MonthPeriod(year: 2026, month: 12).description == "décembre 2026")
    }

    @Test func foundationDateRoundTrip() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Paris"))
        let date = LocalDate(year: 2026, month: 3, day: 29) // jour du passage à l'heure d'été
        #expect(LocalDate(date.date(calendar: calendar), calendar: calendar) == date)
    }
}
