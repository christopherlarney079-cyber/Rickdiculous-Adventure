import Foundation

/// The expected-return presets offered in You → Assumptions.
public enum ReturnPreset: String, Codable, Sendable, CaseIterable, Hashable {
    case cautious
    case moderate
    case historicalUSStocks

    public var expectedReturn: Decimal {
        switch self {
        case .cautious: Decimal(5) / 100
        case .moderate: Decimal(7) / 100
        case .historicalUSStocks: Decimal(10) / 100
        }
    }

    public static let `default` = ReturnPreset.moderate
}

/// Market and tax assumptions. Rates are fractions: 0.07 means 7%.
public struct Assumptions: Codable, Sendable, Hashable {
    public var expectedReturn: Decimal
    public var inflation: Decimal
    /// Sales tax added at checkout when the Check sheet's toggle is on.
    public var salesTaxRate: Decimal
    /// Yearly yield of a high-yield savings account.
    public var savingsAPY: Decimal

    public init(
        expectedReturn: Decimal = ReturnPreset.default.expectedReturn,
        inflation: Decimal = Assumptions.defaultInflation,
        salesTaxRate: Decimal = 0,
        savingsAPY: Decimal = Assumptions.defaultSavingsAPY
    ) {
        self.expectedReturn = expectedReturn
        self.inflation = inflation
        self.salesTaxRate = salesTaxRate
        self.savingsAPY = savingsAPY
    }

    /// realRate = (1 + expectedReturn) ÷ (1 + inflation) − 1
    public var realRate: Double {
        (1 + expectedReturn.asDouble) / (1 + inflation.asDouble) - 1
    }

    public static let defaultInflation = Decimal(3) / 100
    public static let defaultSavingsAPY = Decimal(35) / 1000
}
