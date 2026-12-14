import Foundation

/// The one plain-English reason under a verdict, with the real numbers it quotes already
/// rounded for display. The app turns each case into a String Catalog sentence.
public enum ReasonSentence: Sendable, Hashable {
    // MARK: G1 · Over budget

    /// "It costs more than a month of your spending money ($810)."
    case costsMoreThanAMonthOfSpending(spendingMoney: Decimal)
    /// "Your essentials already use all of your take-home pay."
    /// Also used for part A whenever spending money ≤ 0.
    case essentialsUseAllTakeHome

    // MARK: G2 · Debt first

    /// "Pay down your 24% APR debt first."
    case payDownDebtFirst(aprPercent: Int)

    // MARK: G3 · Thin cushion

    /// "Your emergency fund covers 0.5 months. Build it to 3 first."
    case buildEmergencyFundFirst(months: Decimal)

    // MARK: G4 · Need floor

    /// "You need it. Compare prices, buy refurbished, or get a second quote."
    case needItShopAround

    // MARK: A · Fits your budget

    /// "It's 33% of your monthly spending money."
    case shareOfSpendingMoney(percent: Int)
    /// "It fits easily: 4% of your monthly spending money."
    case fitsEasily(percent: Int)

    // MARK: B · Value per use

    /// "That's about 2 hr 10 min of work per use."
    case workPerUse(WorkDuration)
    /// "About $0.24 per use. Great value."
    case greatValuePerUse(cost: Decimal)

    // MARK: C · Need vs want

    /// "It's a want, not a need."
    case wantNotNeed
    /// "You're not sure you need it."
    case notSureYouNeedIt
    /// "You need it."
    case youNeedIt

    // MARK: D · Impulse check

    /// "You just saw it. Give it a few days."
    case justSawIt
    /// "You've wanted it for a few days. Give it a little longer."
    case wantedAFewDays
    /// "You've wanted it for weeks. Not an impulse."
    case wantedForWeeks

    // MARK: E · Safety net

    /// "Your emergency fund covers 1.5 months; aim for 3."
    case emergencyFundShort(months: Decimal)
    /// The positive form when the cushion is under 3 months:
    /// "You have 2.4 months of essentials saved."
    case cushionInPlace(months: Decimal)
    /// "Add your emergency savings in You to check your safety net."
    case emergencyFundUnknown
    /// "You're carrying 24% APR debt."
    case carryingHighInterestDebt(aprPercent: Int)
    /// "Your safety net is solid."
    case safetyNetSolid

    /// Picks the sentence for a reason part. Worth it explains a strength; every other
    /// verdict explains a weakness.
    init(
        for part: ReasonPart,
        verdict: Verdict,
        purchase: Purchase,
        budget: Budget,
        costPerUse: CostPerUse,
        share: Decimal?
    ) {
        let isStrength = verdict == .worthIt
        let months = budget.emergencyMonths?.roundedHalfUp(scale: 1)
        switch part {
        case .gate(.overBudget):
            self = budget.spendingMoney > 0
                ? .costsMoreThanAMonthOfSpending(spendingMoney: budget.spendingMoney.roundedToCents)
                : .essentialsUseAllTakeHome
        case .gate(.debtFirst):
            self = .payDownDebtFirst(aprPercent: budget.debtAPR.wholePercent)
        case .gate(.thinCushion):
            self = .buildEmergencyFundFirst(months: months ?? 0)
        case .gate(.needFloor):
            self = .needItShopAround
        case .part(.budget):
            if let share {
                self = isStrength
                    ? .fitsEasily(percent: share.wholePercent)
                    : .shareOfSpendingMoney(percent: share.wholePercent)
            } else {
                self = .essentialsUseAllTakeHome
            }
        case .part(.valuePerUse):
            if isStrength {
                self = .greatValuePerUse(cost: costPerUse.cost.roundedToCents)
            } else if budget.netHourly > 0 {
                self = .workPerUse(WorkDuration(hours: costPerUse.cost / budget.netHourly))
            } else {
                // No take-home pay at all, so essentials use all of it. (Part A ties at 0 and
                // wins the tie-break first, so this branch is a safety net.)
                self = .essentialsUseAllTakeHome
            }
        case .part(.necessity):
            switch purchase.necessity {
            case .need: self = .youNeedIt
            case .notSure: self = .notSureYouNeedIt
            case .want: self = .wantNotNeed
            }
        case .part(.impulse):
            switch purchase.wantedFor {
            case .justNow: self = .justSawIt
            case .aFewDays: self = .wantedAFewDays
            case .weeksOrMore: self = .wantedForWeeks
            }
        case .part(.safetyNet):
            if budget.hasHighInterestDebt {
                self = .carryingHighInterestDebt(aprPercent: budget.debtAPR.wholePercent)
            } else if let exact = budget.emergencyMonths, let months {
                if exact >= Scoring.emergencyTargetMonths {
                    self = .safetyNetSolid
                } else {
                    self = isStrength ? .cushionInPlace(months: months) : .emergencyFundShort(months: months)
                }
            } else {
                self = .emergencyFundUnknown
            }
        }
    }
}
