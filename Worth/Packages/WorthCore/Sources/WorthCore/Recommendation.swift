import Foundation

/// "Do this instead": the first step of a standard financial order of operations that applies
/// (spec section 6). Figures are unrounded; display rounds them.
public enum Recommendation: Sendable, Hashable {
    /// 1 · "Put it toward your 24% APR debt."
    /// interestAvoided = perPurchaseTotal × ((1 + APR ÷ 12)^12 − 1), a guaranteed return.
    case payDownDebt(apr: Decimal, interestAvoided: Decimal)
    /// 2 · "Add it to your emergency fund in a high-yield savings account."
    /// oneYearInterest = perPurchaseTotal × APY. newCushionMonths, when savings are known,
    /// = (emergencySavings + perPurchaseTotal) ÷ monthlyEssentials.
    case buildEmergencyFund(apy: Decimal, oneYearInterest: Decimal, newCushionMonths: Decimal?)
    /// 3 · "Raise your 401(k) contribution to get the full match."
    /// instantMatch = perPurchaseTotal × matchRate.
    case getEmployerMatch(matchRate: Decimal, instantMatch: Decimal)
    /// 4 · "Put it in a Roth IRA and buy a low-cost total-market index fund or target-date fund."
    /// valueToday = the today's-dollars value after `years`: at retirement when the age is
    /// known, otherwise after 30 years.
    case investInRothIRA(valueToday: Decimal, years: Int, isAtRetirement: Bool)

    public enum Step: String, Codable, Sendable, CaseIterable, Hashable {
        case highInterestDebt
        case emergencyFund
        case employerMatch
        case invest
    }

    public init(
        price: PriceBreakdown,
        budget: Budget,
        profile: FinancialProfile,
        assumptions: Assumptions,
        growth: GrowthProjection
    ) {
        let total = price.perPurchaseTotal
        if budget.hasHighInterestDebt {
            let monthlyRate = budget.debtAPR.asDouble / 12
            let yearlyGrowth = pow(1 + monthlyRate, 12) - 1
            self = .payDownDebt(apr: budget.debtAPR, interestAvoided: .fromDouble(total.asDouble * yearlyGrowth))
        } else if budget.emergencyMonths.map({ $0 < Scoring.emergencyTargetMonths }) ?? true {
            let newCushion = budget.emergencySavings.flatMap {
                Budget.emergencyMonths(savings: $0 + total, essentials: budget.monthlyEssentials)
            }
            self = .buildEmergencyFund(
                apy: assumptions.savingsAPY,
                oneYearInterest: total * assumptions.savingsAPY,
                newCushionMonths: newCushion
            )
        } else if let matchRate = profile.unclaimedMatchRate, matchRate > 0 {
            self = .getEmployerMatch(matchRate: matchRate, instantMatch: total * matchRate)
        } else {
            let years = growth.headlineYears
            self = .investInRothIRA(
                valueToday: growth.value(afterYears: Double(years), in: .today),
                years: years,
                isAtRetirement: growth.yearsToRetirement != nil
            )
        }
    }

    public var step: Step {
        switch self {
        case .payDownDebt: .highInterestDebt
        case .buildEmergencyFund: .emergencyFund
        case .getEmployerMatch: .employerMatch
        case .investInRothIRA: .invest
        }
    }

    /// The headline dollar figure.
    public var figure: Decimal {
        switch self {
        case .payDownDebt(_, let interestAvoided): interestAvoided
        case .buildEmergencyFund(_, let oneYearInterest, _): oneYearInterest
        case .getEmployerMatch(_, let instantMatch): instantMatch
        case .investInRothIRA(let valueToday, _, _): valueToday
        }
    }

    /// True when the figure is a projection, which displays in whole dollars.
    public var figureIsProjection: Bool { step == .invest }
}

/// The "Automate it" line for repeating purchases:
/// "$139.10 a month → $93,439 in 30 years (today's dollars)."
public struct AutomatePlan: Sendable, Hashable {
    public static let years = 30

    public let monthlyAmount: Decimal
    public let years: Int
    /// Today's-dollars value of investing `monthlyAmount` every month for `years`.
    public let valueToday: Decimal

    /// `nil` for one-time purchases.
    public init?(price: PriceBreakdown, growth: GrowthProjection) {
        guard price.isRepeating else { return nil }
        monthlyAmount = price.monthlyCost
        years = Self.years
        valueToday = growth.value(afterYears: Double(Self.years), in: .today)
    }
}
