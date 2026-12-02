/// Formatage français déterministe (indépendant de la locale de l'appareil),
/// utilisé à l'écran comme dans les PDF.
public enum FrenchFormat {
    /// Espace fine insécable entre les milliers (norme typographique française).
    public static let groupSeparator = "\u{202F}"
    /// Espace insécable avant le symbole monétaire ou « % ».
    public static let unitSpace = "\u{00A0}"

    public static let monthNames = [
        "janvier", "février", "mars", "avril", "mai", "juin",
        "juillet", "août", "septembre", "octobre", "novembre", "décembre",
    ]

    /// `1 234,56 €` — ou `1 235 €` si `showsCents` est faux (arrondi au plus proche).
    public static func amount(_ money: Money, currencySymbol: String = "€", showsCents: Bool = true) -> String {
        let sign = money.cents < 0 ? "-" : ""
        let magnitude = money.cents.magnitude
        if showsCents {
            let euros = magnitude / 100
            let cents = magnitude % 100
            return sign + grouped(euros) + "," + twoDigits(Int(cents)) + unitSpace + currencySymbol
        } else {
            let euros = (magnitude + 50) / 100
            return sign + grouped(euros) + unitSpace + currencySymbol
        }
    }

    /// Nombre décimal à virgule fixe : `fixed(14577, fractionDigits: 2)` → `145,77`.
    public static func fixed(_ value: Int, fractionDigits: Int) -> String {
        guard fractionDigits > 0 else { return (value < 0 ? "-" : "") + grouped(value.magnitude) }
        var divisor: UInt = 1
        for _ in 0..<fractionDigits { divisor *= 10 }
        let magnitude = value.magnitude
        let integerPart = magnitude / divisor
        let fraction = String(magnitude % divisor)
        let paddedFraction = String(repeating: "0", count: fractionDigits - fraction.count) + fraction
        return (value < 0 ? "-" : "") + grouped(integerPart) + "," + paddedFraction
    }

    /// Taux en points de base : `375` → `3,75 %`.
    public static func percent(basisPoints: Int) -> String {
        fixed(basisPoints, fractionDigits: 2) + unitSpace + "%"
    }

    /// `jj/mm/aaaa`.
    public static func date(_ date: LocalDate) -> String {
        "\(twoDigits(date.day))/\(twoDigits(date.month))/\(date.year)"
    }

    /// « décembre 2026 ».
    public static func month(_ period: MonthPeriod) -> String {
        "\(monthName(period.month)) \(period.year)"
    }

    /// « 5 décembre 2026 ».
    public static func longDate(_ date: LocalDate) -> String {
        let day = date.day == 1 ? "1er" : String(date.day)
        return "\(day) \(monthName(date.month)) \(date.year)"
    }

    public static func monthName(_ month: Int) -> String {
        guard (1...12).contains(month) else { return "" }
        return monthNames[month - 1]
    }

    static func grouped(_ value: UInt) -> String {
        let digits = Array(String(value))
        var result = ""
        for (index, digit) in digits.enumerated() {
            if index > 0 && (digits.count - index) % 3 == 0 {
                result += groupSeparator
            }
            result.append(digit)
        }
        return result
    }

    static func twoDigits(_ value: Int) -> String {
        value < 10 ? "0\(value)" : String(value)
    }
}
