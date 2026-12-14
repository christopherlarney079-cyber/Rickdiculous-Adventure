import Foundation

/// What the purchase really costs (spec section 4, "Price").
public struct PriceBreakdown: Sendable, Hashable {
    /// The sticker price.
    public let price: Decimal
    /// The sales tax rate applied: the profile's rate, or 0 with the toggle off.
    public let salesTaxRate: Decimal
    /// price × (1 + salesTax), rounded to cents half-up, like a store.
    public let perPurchaseTotal: Decimal
    /// Repeating purchases only.
    public let purchasesPerYear: Int?
    /// perPurchaseTotal × purchasesPerYear, rounded to cents. Repeating purchases only.
    public let annualCost: Decimal?
    /// One-time: perPurchaseTotal. Repeats: annualCost ÷ 12 (not rounded).
    public let monthlyCost: Decimal

    public init(purchase: Purchase, salesTaxRate: Decimal) {
        let rate = purchase.addsSalesTax ? salesTaxRate : 0
        price = purchase.price
        self.salesTaxRate = rate
        perPurchaseTotal = (purchase.price * (1 + rate)).roundedToCents
        switch purchase.kind {
        case .oneTime:
            purchasesPerYear = nil
            annualCost = nil
            monthlyCost = perPurchaseTotal
        case .repeats(let cadence):
            let annual = (perPurchaseTotal * Decimal(cadence.purchasesPerYear)).roundedToCents
            purchasesPerYear = cadence.purchasesPerYear
            annualCost = annual
            monthlyCost = annual / 12
        }
    }

    public var isRepeating: Bool { annualCost != nil }

    /// What skipping saves: the one-time total, or a year of a repeating purchase
    /// ("Skip it · Save $266.43" / "Save $1,669.20 a year").
    public var savedBySkipping: Decimal { annualCost ?? perPurchaseTotal }
}

/// A length of work, rounded to the nearest minute.
public struct WorkDuration: Sendable, Hashable, Comparable {
    public let totalMinutes: Int

    public init(totalMinutes: Int) {
        self.totalMinutes = totalMinutes
    }

    /// Hours × 60, rounded half-up to the nearest minute.
    public init(hours: Decimal) {
        totalMinutes = (hours * 60).roundedInt
    }

    /// The "X" in "X hr Y min".
    public var hours: Int { totalMinutes / 60 }
    /// The "Y" in "X hr Y min".
    public var minutes: Int { totalMinutes % 60 }
    /// Under an hour, show "Y min" alone.
    public var isUnderAnHour: Bool { totalMinutes < 60 }

    public static func < (lhs: WorkDuration, rhs: WorkDuration) -> Bool {
        lhs.totalMinutes < rhs.totalMinutes
    }
}

/// The price in hours of the person's own work (spec section 4, "Time cost").
public struct TimeCost: Sendable, Hashable {
    /// perPurchaseTotal ÷ netHourly, or annualCost ÷ netHourly for repeats (per year).
    public let workHours: Decimal
    public let duration: WorkDuration
    /// workHours ÷ (hoursPerWeek ÷ 5), unrounded. `nil` when hours per week is 0.
    public let workdays: Decimal?
    /// True for repeating purchases: the figures are per year.
    public let isPerYear: Bool

    /// `nil` when take-home pay per hour isn't above 0 (no pay entered).
    public init?(price: PriceBreakdown, budget: Budget) {
        guard budget.netHourly > 0 else { return nil }
        let amount = price.annualCost ?? price.perPurchaseTotal
        workHours = amount / budget.netHourly
        duration = WorkDuration(hours: workHours)
        let hoursPerDay = budget.hoursPerWeek / 5
        workdays = hoursPerDay > 0 ? workHours / hoursPerDay : nil
        isPerYear = price.isRepeating
    }

    /// Workdays to one decimal, half-up: "2.6 workdays".
    public var displayWorkdays: Decimal? { workdays?.roundedHalfUp(scale: 1) }
}

/// What each use costs (spec section 4, "Cost per use").
public struct CostPerUse: Sendable, Hashable {
    /// One-time: 1 for Just once, otherwise max(1, usesPerYear × lifespanYears).
    /// `nil` for repeating purchases.
    public let totalUses: Decimal?
    /// perPurchaseTotal ÷ totalUses; for repeats, perPurchaseTotal. Not rounded.
    public let cost: Decimal

    public init(purchase: Purchase, price: PriceBreakdown) {
        switch purchase.kind {
        case .repeats:
            totalUses = nil
            cost = price.perPurchaseTotal
        case .oneTime(let usage, let lifespan):
            let uses: Decimal
            if let perYear = usage.usesPerYear {
                uses = max(1, Decimal(perYear) * Decimal(lifespan.months) / 12)
            } else {
                uses = 1
            }
            totalUses = uses
            cost = price.perPurchaseTotal / uses
        }
    }
}
