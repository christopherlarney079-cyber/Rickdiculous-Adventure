import Foundation

/// Pay and budget figures derived from a profile (spec section 4, "Pay and budget").
public struct Budget: Sendable, Hashable {
    public let grossHourly: Decimal
    public let netHourly: Decimal
    public let monthlyTakeHome: Decimal
    /// The essentials used for the math: the person's number, or 60% of take-home pay if skipped.
    public let monthlyEssentials: Decimal
    public let essentialsAreEstimated: Bool
    /// May be ≤ 0.
    public let spendingMoney: Decimal
    /// `nil` when emergency savings were skipped.
    public let emergencySavings: Decimal?
    /// `nil` (unknown) when emergency savings were skipped.
    public let emergencyMonths: Decimal?
    public let hasHighInterestDebt: Bool
    public let debtAPR: Decimal
    public let hoursPerWeek: Decimal

    public init(_ profile: FinancialProfile) {
        let hours = profile.hoursPerWeek
        switch profile.payType {
        case .hourly:
            grossHourly = profile.payAmount
        case .salary:
            grossHourly = hours > 0 ? profile.payAmount / (hours * 52) : 0
        }
        netHourly = grossHourly * (1 - profile.taxRate)
        monthlyTakeHome = netHourly * hours * 52 / 12
        if let essentials = profile.monthlyEssentials {
            monthlyEssentials = essentials
            essentialsAreEstimated = false
        } else {
            monthlyEssentials = monthlyTakeHome * FinancialProfile.skippedEssentialsShare
            essentialsAreEstimated = true
        }
        spendingMoney = monthlyTakeHome - monthlyEssentials
        emergencySavings = profile.emergencySavings
        emergencyMonths = Budget.emergencyMonths(savings: profile.emergencySavings, essentials: monthlyEssentials)
        hasHighInterestDebt = profile.debtBalance > 0 && profile.debtAPR >= FinancialProfile.highInterestAPR
        debtAPR = profile.debtAPR
        hoursPerWeek = hours
    }

    /// emergencyMonths = savings ÷ essentials. If essentials = 0: 3 when savings > 0, else 0.
    /// Unknown (`nil`) when savings were skipped.
    public static func emergencyMonths(savings: Decimal?, essentials: Decimal) -> Decimal? {
        guard let savings else { return nil }
        if essentials <= 0 { return savings > 0 ? 3 : 0 }
        return savings / essentials
    }
}
