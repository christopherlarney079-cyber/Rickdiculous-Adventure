import Foundation

/// Everything the Result screen shows for one purchase, computed in one place.
public struct Evaluation: Sendable, Hashable {
    public let purchase: Purchase
    public let profile: FinancialProfile
    public let assumptions: Assumptions
    public let budget: Budget
    public let price: PriceBreakdown
    /// `nil` when no pay has been entered.
    public let timeCost: TimeCost?
    public let costPerUse: CostPerUse
    public let growth: GrowthProjection
    public let verdict: VerdictResult
    public let recommendation: Recommendation
    /// Repeating purchases only.
    public let automate: AutomatePlan?

    public init(purchase: Purchase, profile: FinancialProfile, assumptions: Assumptions) {
        let budget = Budget(profile)
        let price = PriceBreakdown(purchase: purchase, salesTaxRate: assumptions.salesTaxRate)
        let costPerUse = CostPerUse(purchase: purchase, price: price)
        let growth = GrowthProjection(price: price, assumptions: assumptions, yearsToRetirement: profile.yearsToRetirement)

        self.purchase = purchase
        self.profile = profile
        self.assumptions = assumptions
        self.budget = budget
        self.price = price
        self.timeCost = TimeCost(price: price, budget: budget)
        self.costPerUse = costPerUse
        self.growth = growth
        self.verdict = VerdictResult(purchase: purchase, price: price, costPerUse: costPerUse, budget: budget)
        self.recommendation = Recommendation(
            price: price,
            budget: budget,
            profile: profile,
            assumptions: assumptions,
            growth: growth
        )
        self.automate = AutomatePlan(price: price, growth: growth)
    }
}
