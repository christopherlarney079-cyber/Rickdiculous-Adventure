import Foundation

/// Which dollars a projection is shown in.
public enum DollarView: String, Codable, Sendable, CaseIterable, Hashable {
    /// Today's purchasing power. The default.
    case today
    /// Nominal dollars in that future year.
    case future
}

/// One yearly point on the growth chart.
public struct GrowthPoint: Sendable, Hashable, Identifiable {
    public let year: Int
    public let value: Decimal
    public let amountPutIn: Decimal

    public var growth: Decimal { value - amountPutIn }
    public var id: Int { year }
}

/// What the money could grow to if invested instead (spec section 4, "Growth if invested").
/// Values are computed in today's dollars, then converted.
public struct GrowthProjection: Sendable, Hashable {
    public enum Contribution: Sendable, Hashable {
        /// A one-time purchase, invested now.
        case lumpSum(Decimal)
        /// A repeating purchase: `monthly` deposited at the end of each month,
        /// constant in today's dollars.
        case monthly(Decimal, annual: Decimal)
    }

    /// The 10- and 30-year horizons every result shows.
    public static let standardHorizons = [10, 30]

    public let contribution: Contribution
    public let expectedReturn: Double
    public let inflation: Double
    /// (1 + expectedReturn) ÷ (1 + inflation) − 1
    public let realRate: Double
    /// retirementAge − age, when that's above 0.
    public let yearsToRetirement: Int?

    public init(contribution: Contribution, assumptions: Assumptions, yearsToRetirement: Int?) {
        self.contribution = contribution
        expectedReturn = assumptions.expectedReturn.asDouble
        inflation = assumptions.inflation.asDouble
        realRate = assumptions.realRate
        if let yearsToRetirement, yearsToRetirement > 0 {
            self.yearsToRetirement = yearsToRetirement
        } else {
            self.yearsToRetirement = nil
        }
    }

    public init(price: PriceBreakdown, assumptions: Assumptions, yearsToRetirement: Int?) {
        let contribution: Contribution
        if let annual = price.annualCost {
            contribution = .monthly(price.monthlyCost, annual: annual)
        } else {
            contribution = .lumpSum(price.perPurchaseTotal)
        }
        self.init(contribution: contribution, assumptions: assumptions, yearsToRetirement: yearsToRetirement)
    }

    /// 10 years, 30 years, and years to retirement when that's above 0.
    public var horizons: [Int] {
        if let yearsToRetirement { return Self.standardHorizons + [yearsToRetirement] }
        return Self.standardHorizons
    }

    /// The chart plots yearly points from 0 to the longest horizon.
    public var chartYears: ClosedRange<Int> { 0...(horizons.max() ?? 30) }

    /// The headline horizon: retirement when known, otherwise the longest standard horizon.
    public var headlineYears: Int { yearsToRetirement ?? (Self.standardHorizons.max() ?? 30) }

    public func value(afterYears years: Double, in view: DollarView) -> Decimal {
        .fromDouble(valueDouble(afterYears: years, in: view))
    }

    /// One-time: perPurchaseTotal in both views. Repeats: annualCost × n in today's dollars;
    /// monthlyCost × g × (g^(12n) − 1) ÷ (g − 1) in future dollars, g = (1 + inflation)^(1/12).
    public func amountPutIn(afterYears years: Double, in view: DollarView) -> Decimal {
        switch contribution {
        case .lumpSum(let amount):
            return amount
        case .monthly(let monthly, let annual):
            switch view {
            case .today:
                return annual * .fromDouble(years)
            case .future:
                let g = pow(1 + inflation, 1.0 / 12)
                if inflation == 0 || g == 1 {
                    return monthly * 12 * .fromDouble(years)
                }
                let m = monthly.asDouble
                return .fromDouble(m * g * (pow(g, 12 * years) - 1) / (g - 1))
            }
        }
    }

    /// Growth = value − amount put in, in the same view.
    public func growth(afterYears years: Double, in view: DollarView) -> Decimal {
        value(afterYears: years, in: view) - amountPutIn(afterYears: years, in: view)
    }

    public func points(in view: DollarView) -> [GrowthPoint] {
        chartYears.map { year in
            GrowthPoint(
                year: year,
                value: value(afterYears: Double(year), in: view),
                amountPutIn: amountPutIn(afterYears: Double(year), in: view)
            )
        }
    }

    func valueDouble(afterYears n: Double, in view: DollarView) -> Double {
        let today = todayValueDouble(afterYears: n)
        switch view {
        case .today: return today
        case .future: return today * pow(1 + inflation, n)
        }
    }

    func todayValueDouble(afterYears n: Double) -> Double {
        switch contribution {
        case .lumpSum(let amount):
            // today(n) = perPurchaseTotal × (1 + realRate)^n
            return amount.asDouble * pow(1 + realRate, n)
        case .monthly(let monthly, _):
            // today(n) = monthlyCost × ((1 + realRate)^n − 1) ÷ i, i = (1 + realRate)^(1/12) − 1
            let m = monthly.asDouble
            let i = pow(1 + realRate, 1.0 / 12) - 1
            if realRate == 0 || i == 0 { return m * 12 * n }
            return m * (pow(1 + realRate, n) - 1) / i
        }
    }
}

/// "Grown since you skipped it" on the Saved tab.
public enum SkippedGrowth {
    /// n = daysSinceSkip ÷ 365.25, counting fractional days. Never negative.
    public static func years(from skippedAt: Date, to now: Date) -> Double {
        max(0, now.timeIntervalSince(skippedAt)) / 86_400 / 365.25
    }

    /// The one-time formula in today's dollars: amount × (1 + realRate)^n.
    public static func valueNow(of amount: Decimal, skippedAt: Date, now: Date, assumptions: Assumptions) -> Decimal {
        GrowthProjection(contribution: .lumpSum(amount), assumptions: assumptions, yearsToRetirement: nil)
            .value(afterYears: years(from: skippedAt, to: now), in: .today)
    }
}
