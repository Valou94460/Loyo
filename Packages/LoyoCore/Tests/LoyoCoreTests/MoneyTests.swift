import Testing
@testable import LoyoCore

@Suite("Montants et formatage français")
struct MoneyTests {
    @Test("Arrondi demi s'éloignant de zéro", arguments: [
        (7, 2, 4), (-7, 2, -4), (5, 3, 2), (4, 3, 1), (-5, 3, -2), (10, 5, 2),
    ])
    func rounding(numerator: Int, denominator: Int, expected: Int) {
        #expect(Rounding.divideHalfAwayFromZero(numerator, by: denominator) == expected)
    }

    @Test func arithmetic() {
        let rent = Money(euros: 780)
        let charges = Money(euros: 60, cents: 50)
        #expect((rent + charges).cents == 84_050)
        #expect((rent - charges).cents == 71_950)
        #expect((charges * 12).cents == 72_600)
        #expect([rent, charges, .zero].sum() == Money(cents: 84_050))
        #expect(Money(euros: -12, cents: 34).cents == -1_234)
    }

    @Test func scaledRoundsToNearestCent() {
        // 780 € × 17/31 = 427,741… → 427,74 €
        #expect(Money(euros: 780).scaled(by: 17, over: 31) == Money(euros: 427, cents: 74))
        // 0,05 € × 1/2 = 0,025 → 0,03 €
        #expect(Money(cents: 5).scaled(by: 1, over: 2) == Money(cents: 3))
    }

    @Test func frenchAmountFormat() {
        let nnbsp = "\u{202F}"
        let nbsp = "\u{00A0}"
        #expect(FrenchFormat.amount(Money(cents: 123_456)) == "1\(nnbsp)234,56\(nbsp)€")
        #expect(FrenchFormat.amount(Money(cents: 5)) == "0,05\(nbsp)€")
        #expect(FrenchFormat.amount(Money(cents: -100_000_000)) == "-1\(nnbsp)000\(nnbsp)000,00\(nbsp)€")
        #expect(FrenchFormat.amount(Money(cents: 123_450), showsCents: false) == "1\(nnbsp)235\(nbsp)€")
        #expect(FrenchFormat.amount(Money(euros: 999)) == "999,00\(nbsp)€")
    }

    @Test func fixedAndPercentFormat() {
        #expect(FrenchFormat.fixed(14_577, fractionDigits: 2) == "145,77")
        #expect(FrenchFormat.fixed(5, fractionDigits: 2) == "0,05")
        #expect(FrenchFormat.percent(basisPoints: 375) == "3,75\u{00A0}%")
    }

    @Test("Lecture des saisies utilisateur", arguments: [
        ("1 234,56", 123_456), ("1234.5", 123_450), ("780 €", 78_000), ("0,5", 50),
        (",75", 75), ("-12,30", -1_230), ("1\u{202F}000", 100_000),
    ])
    func parsingValidInput(input: String, cents: Int) {
        #expect(Money(parsing: input) == Money(cents: cents))
    }

    @Test(arguments: ["", "abc", "12,345", "1,2,3", "12a", ",", "€"])
    func parsingInvalidInput(input: String) {
        #expect(Money(parsing: input) == nil)
    }
}
