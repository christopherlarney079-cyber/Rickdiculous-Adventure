import Foundation

// Money is always `Decimal`. Ratios and exponent math run in `Double` and come back
// through `Decimal.fromDouble(_:)`. Values are rounded only where the spec says so
// (store-style totals) or for display.

extension Decimal {
    /// Rounds to `scale` decimal places with ties going away from zero ("half-up"),
    /// the way a store register rounds.
    public func roundedHalfUp(scale: Int) -> Decimal {
        var value = self
        var result = Decimal()
        NSDecimalRound(&result, &value, scale, .plain)
        return result
    }

    /// Rounded to cents, half-up. Everything that isn't a projection displays this way.
    public var roundedToCents: Decimal { roundedHalfUp(scale: 2) }

    /// Rounded to whole dollars, half-up. Projections display this way.
    public var roundedToDollars: Decimal { roundedHalfUp(scale: 0) }

    /// Rounded half-up to a whole number, clamped to `Int`'s range. NaN gives 0.
    public var roundedInt: Int {
        guard !isNaN else { return 0 }
        let whole = roundedHalfUp(scale: 0)
        if let value = Int(whole.description) { return value }
        return whole < 0 ? .min : .max
    }

    /// A fraction as a whole-number percentage, half-up: 0.3289 → 33.
    public var wholePercent: Int { (self * 100).roundedInt }

    /// The nearest `Double`, parsed from the exact decimal digits so every platform agrees.
    public var asDouble: Double { Double(description) ?? .nan }

    /// Brings a `Double` result of exponent math back to money. Keeps six decimal places,
    /// far below a cent, so display rounding is unaffected. Non-finite input gives `.nan`.
    public static func fromDouble(_ value: Double) -> Decimal {
        guard value.isFinite else { return .nan }
        // Anything that would print as "-0.000000" is zero; never let a negative zero through.
        guard abs(value) >= 0.000_000_5 else { return 0 }
        return Decimal(string: String(format: "%.6f", value)) ?? .nan
    }
}
