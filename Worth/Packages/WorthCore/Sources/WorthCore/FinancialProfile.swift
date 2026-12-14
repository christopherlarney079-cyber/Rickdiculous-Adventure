import Foundation

/// How the person is paid.
public enum PayType: String, Codable, Sendable, CaseIterable, Hashable {
    case hourly
    case salary
}

/// Everything Worth knows about the person's money. Rates are fractions: 0.2 means 20%.
public struct FinancialProfile: Codable, Sendable, Hashable {
    public var payType: PayType
    /// The hourly rate, or the yearly salary, before taxes.
    public var payAmount: Decimal
    public var hoursPerWeek: Decimal
    /// Share of pay taken by taxes.
    public var taxRate: Decimal
    /// Rent, bills, groceries, and minimum debt payments per month.
    /// `nil` means skipped: Worth then uses 60% of take-home pay.
    public var monthlyEssentials: Decimal?
    /// Emergency savings in dollars. `nil` means skipped (unknown).
    public var emergencySavings: Decimal?
    /// High-interest debt balance. 0 means none.
    public var debtBalance: Decimal
    public var debtAPR: Decimal
    /// `nil` means skipped: results then show 10- and 30-year horizons only.
    public var age: Int?
    public var retirementAge: Int
    /// The match rate (0.5 or 1.0) of an employer 401(k) match the person isn't fully getting.
    /// `nil` means the toggle is off.
    public var unclaimedMatchRate: Decimal?

    public init(
        payType: PayType = .hourly,
        payAmount: Decimal = 0,
        hoursPerWeek: Decimal = FinancialProfile.defaultHoursPerWeek,
        taxRate: Decimal = FinancialProfile.defaultTaxRate,
        monthlyEssentials: Decimal? = nil,
        emergencySavings: Decimal? = nil,
        debtBalance: Decimal = 0,
        debtAPR: Decimal = 0,
        age: Int? = nil,
        retirementAge: Int = FinancialProfile.defaultRetirementAge,
        unclaimedMatchRate: Decimal? = nil
    ) {
        self.payType = payType
        self.payAmount = payAmount
        self.hoursPerWeek = hoursPerWeek
        self.taxRate = taxRate
        self.monthlyEssentials = monthlyEssentials
        self.emergencySavings = emergencySavings
        self.debtBalance = debtBalance
        self.debtAPR = debtAPR
        self.age = age
        self.retirementAge = retirementAge
        self.unclaimedMatchRate = unclaimedMatchRate
    }

    /// retirementAge − age, when that's above 0.
    public var yearsToRetirement: Int? {
        guard let age else { return nil }
        let years = retirementAge - age
        return years > 0 ? years : nil
    }
}

extension FinancialProfile {
    public static let defaultHoursPerWeek: Decimal = 40
    public static let defaultTaxRate = Decimal(20) / 100
    public static let defaultRetirementAge = 65
    /// When essentials are skipped, they're assumed to take this share of take-home pay.
    public static let skippedEssentialsShare = Decimal(6) / 10
    /// Debt at or above this APR counts as high-interest.
    public static let highInterestAPR = Decimal(8) / 100
    /// The 401(k) match rates the onboarding toggle offers.
    public static let matchRateOptions: [Decimal] = [Decimal(5) / 10, 1]
}
