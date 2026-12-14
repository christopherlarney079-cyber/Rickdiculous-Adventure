import Foundation

/// The answer at the top of a result.
public enum Verdict: String, Codable, Sendable, CaseIterable, Hashable, Comparable {
    case skipIt
    case thinkItOver
    case worthIt

    /// 70 and up is Worth it; 45–69 is Think it over; under 45 is Skip it.
    public init(displayScore: Int) {
        if displayScore >= Scoring.worthItMinimumScore {
            self = .worthIt
        } else if displayScore >= Scoring.thinkItOverMinimumScore {
            self = .thinkItOver
        } else {
            self = .skipIt
        }
    }

    private var rank: Int {
        switch self {
        case .skipIt: 0
        case .thinkItOver: 1
        case .worthIt: 2
        }
    }

    public static func < (lhs: Verdict, rhs: Verdict) -> Bool { lhs.rank < rhs.rank }
}

/// The five parts of the score, declared in tie-break order A, B, C, D, E.
public enum ScorePart: String, Codable, Sendable, CaseIterable, Hashable {
    /// A · Fits your budget
    case budget
    /// B · Value per use
    case valuePerUse
    /// C · Need vs want
    case necessity
    /// D · Impulse check
    case impulse
    /// E · Safety net (E1 + E2)
    case safetyNet

    public var letter: String {
        switch self {
        case .budget: "A"
        case .valuePerUse: "B"
        case .necessity: "C"
        case .impulse: "D"
        case .safetyNet: "E"
        }
    }

    public var maxPoints: Double {
        switch self {
        case .budget: 30
        case .valuePerUse: 20
        case .necessity: 20
        case .impulse: 10
        case .safetyNet: 20
        }
    }
}

/// Rules that override the score-based verdict, applied in order G1–G4.
public enum Gate: String, Codable, Sendable, CaseIterable, Hashable {
    /// G1 · Over budget: non-need and share > 1 → Skip it.
    case overBudget
    /// G2 · Debt first: non-need and high-interest debt → at most Think it over.
    case debtFirst
    /// G3 · Thin cushion: non-need, emergency fund under 1 month, share > 0.10 → at most Think it over.
    case thinCushion
    /// G4 · Need floor: a need is never below Think it over.
    case needFloor

    public var code: String {
        switch self {
        case .overBudget: "G1"
        case .debtFirst: "G2"
        case .thinCushion: "G3"
        case .needFloor: "G4"
        }
    }
}

/// Which sentence explains the verdict: a recorded gate, or a score part.
public enum ReasonPart: Sendable, Hashable {
    case part(ScorePart)
    case gate(Gate)

    /// "A"–"E" or "G1"–"G4", as the spec names them.
    public var code: String {
        switch self {
        case .part(let part): part.letter
        case .gate(let gate): gate.code
        }
    }
}

/// How long to wait before deciding.
public enum SuggestedWait: String, Codable, Sendable, CaseIterable, Hashable {
    case twentyFourHours
    case seventyTwoHours
    case thirtyDays

    /// share < 0.10 → 24 hours; share ≤ 0.50 → 72 hours; above 0.50 → 30 days.
    public init(share: Double) {
        if share < Scoring.shortWaitMaxShare {
            self = .twentyFourHours
        } else if share <= Scoring.mediumWaitMaxShare {
            self = .seventyTwoHours
        } else {
            self = .thirtyDays
        }
    }

    public var hours: Int {
        switch self {
        case .twentyFourHours: 24
        case .seventyTwoHours: 72
        case .thirtyDays: 30 * 24
        }
    }

    public var duration: TimeInterval { TimeInterval(hours) * 3600 }
}

/// The scoring constants of spec section 5, in one place so the
/// "How Worth calculates" page can quote them.
public enum Scoring {
    public static let budgetBestShare = 0.05
    public static let budgetWorstShare = 0.50
    public static let valueBestMinutes = 10.0
    public static let valueWorstMinutes = 480.0
    public static let emergencyFundMaxPoints = 10.0
    public static let unknownEmergencyFundPoints = 5.0
    public static let noHighInterestDebtPoints = 10.0
    /// Months of essentials an emergency fund should cover.
    public static let emergencyTargetMonths: Decimal = 3

    public static let worthItMinimumScore = 70
    public static let thinkItOverMinimumScore = 45

    public static let overBudgetShare = 1.0
    public static let thinCushionMonths: Decimal = 1
    public static let thinCushionShare = 0.10

    public static let shortWaitMaxShare = 0.10
    public static let mediumWaitMaxShare = 0.50

    /// Need 20 · Not sure 12 · Want 8
    public static func points(for necessity: Necessity) -> Double {
        switch necessity {
        case .need: 20
        case .notSure: 12
        case .want: 8
        }
    }

    /// Just now 0 · A few days 5 · Weeks or more 10
    public static func points(for wantedFor: WantedFor) -> Double {
        switch wantedFor {
        case .justNow: 0
        case .aFewDays: 5
        case .weeksOrMore: 10
        }
    }

    /// Full points when x ≤ best, 0 when x ≥ worst, linear in between.
    public static func scale(_ x: Double, best: Double, worst: Double, points: Double) -> Double {
        if x.isNaN { return 0 }
        if x <= best { return points }
        if x >= worst { return 0 }
        return points * (worst - x) / (worst - best)
    }

    /// Removes binary floating-point noise (far below anything displayed) so a sum that is
    /// exactly 69.5 rounds to 70, and parts that tie exactly are treated as tied.
    static func denoised(_ x: Double) -> Double {
        guard x.isFinite else { return x }
        return (x * 1e9).rounded() / 1e9
    }
}

/// The points behind a score.
public struct ScoreParts: Sendable, Hashable {
    /// A · Fits your budget, 0–30
    public let budget: Double
    /// B · Value per use, 0–20
    public let valuePerUse: Double
    /// C · Need vs want, 0–20
    public let necessity: Double
    /// D · Impulse check, 0–10
    public let impulse: Double
    /// E1 · Emergency fund, 0–10
    public let emergencyFund: Double
    /// E2 · No high-interest debt, 0 or 10
    public let noHighInterestDebt: Double

    /// E = E1 + E2, 0–20
    public var safetyNet: Double { emergencyFund + noHighInterestDebt }

    /// score = A + B + C + D + E
    public var total: Double { budget + valuePerUse + necessity + impulse + safetyNet }

    public func points(for part: ScorePart) -> Double {
        switch part {
        case .budget: budget
        case .valuePerUse: valuePerUse
        case .necessity: necessity
        case .impulse: impulse
        case .safetyNet: safetyNet
        }
    }

    public func fraction(of part: ScorePart) -> Double { points(for: part) / part.maxPoints }
}

/// The verdict engine (spec section 5).
public struct VerdictResult: Sendable, Hashable {
    /// monthlyCost ÷ spendingMoney; `.infinity` when spending money ≤ 0.
    public let share: Double
    /// costPerUse ÷ netHourly × 60; `.infinity` when there's no pay to divide by.
    public let minutesPerUse: Double
    public let parts: ScoreParts
    /// score rounded half-up.
    public let displayScore: Int
    /// The verdict from the score alone, before gates.
    public let baseVerdict: Verdict
    public let verdict: Verdict
    /// The recorded gate, if any. At most one can be recorded.
    public let gate: Gate?
    public let reasonPart: ReasonPart
    public let reason: ReasonSentence
    public let suggestedWait: SuggestedWait

    public var score: Double { parts.total }

    public init(purchase: Purchase, price: PriceBreakdown, costPerUse: CostPerUse, budget: Budget) {
        // A · Fits your budget
        let shareDecimal: Decimal? = budget.spendingMoney > 0 ? price.monthlyCost / budget.spendingMoney : nil
        let share = shareDecimal?.asDouble ?? .infinity
        let budgetPoints = shareDecimal == nil ? 0 : Scoring.scale(
            share,
            best: Scoring.budgetBestShare,
            worst: Scoring.budgetWorstShare,
            points: ScorePart.budget.maxPoints
        )

        // B · Value per use
        let minutesPerUse: Double
        if costPerUse.cost <= 0 {
            minutesPerUse = 0
        } else if budget.netHourly > 0 {
            minutesPerUse = (costPerUse.cost / budget.netHourly * 60).asDouble
        } else {
            minutesPerUse = .infinity
        }
        let valuePoints = Scoring.scale(
            minutesPerUse,
            best: Scoring.valueBestMinutes,
            worst: Scoring.valueWorstMinutes,
            points: ScorePart.valuePerUse.maxPoints
        )

        // E · Safety net
        let emergencyFundPoints: Double
        if let months = budget.emergencyMonths {
            let ratio = (months / Scoring.emergencyTargetMonths).asDouble
            emergencyFundPoints = Scoring.emergencyFundMaxPoints * min(max(ratio, 0), 1)
        } else {
            emergencyFundPoints = Scoring.unknownEmergencyFundPoints
        }

        let parts = ScoreParts(
            budget: budgetPoints,
            valuePerUse: valuePoints,
            necessity: Scoring.points(for: purchase.necessity),
            impulse: Scoring.points(for: purchase.wantedFor),
            emergencyFund: emergencyFundPoints,
            noHighInterestDebt: budget.hasHighInterestDebt ? 0 : Scoring.noHighInterestDebtPoints
        )
        let displayScore = Int(Scoring.denoised(parts.total).rounded(.toNearestOrAwayFromZero))
        let baseVerdict = Verdict(displayScore: displayScore)

        // Gates, in order. G1 is recorded whenever it holds; G2–G4 only when they change the verdict.
        let isNonNeed = purchase.necessity != .need
        var verdict = baseVerdict
        var gate: Gate?
        if isNonNeed && share > Scoring.overBudgetShare {
            verdict = .skipIt
            gate = .overBudget
        } else {
            if isNonNeed && budget.hasHighInterestDebt && verdict > .thinkItOver {
                verdict = .thinkItOver
                gate = .debtFirst
            }
            if isNonNeed, let months = budget.emergencyMonths, months < Scoring.thinCushionMonths,
               share > Scoring.thinCushionShare, verdict > .thinkItOver {
                verdict = .thinkItOver
                gate = .thinCushion
            }
            if !isNonNeed && verdict < .thinkItOver {
                verdict = .thinkItOver
                gate = .needFloor
            }
        }

        let reasonPart: ReasonPart
        if let gate {
            reasonPart = .gate(gate)
        } else {
            reasonPart = .part(Self.explainingPart(for: verdict, parts: parts))
        }

        self.share = share
        self.minutesPerUse = minutesPerUse
        self.parts = parts
        self.displayScore = displayScore
        self.baseVerdict = baseVerdict
        self.verdict = verdict
        self.gate = gate
        self.reasonPart = reasonPart
        self.reason = ReasonSentence(
            for: reasonPart,
            verdict: verdict,
            purchase: purchase,
            budget: budget,
            costPerUse: costPerUse,
            share: shareDecimal
        )
        self.suggestedWait = SuggestedWait(share: share)
    }

    /// Worth it: the part with the highest fraction of its max. Otherwise: the lowest.
    /// Ties go in the order A, B, C, D, E.
    static func explainingPart(for verdict: Verdict, parts: ScoreParts) -> ScorePart {
        let candidates = ScorePart.allCases.map { (part: $0, fraction: Scoring.denoised(parts.fraction(of: $0))) }
        var chosen = candidates[0]
        for candidate in candidates.dropFirst() {
            let isBetter = verdict == .worthIt
                ? candidate.fraction > chosen.fraction
                : candidate.fraction < chosen.fraction
            if isBetter { chosen = candidate }
        }
        return chosen.part
    }
}
