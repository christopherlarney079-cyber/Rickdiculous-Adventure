import Foundation
import Testing
@testable import WorthCore

/// The edge cases section 7 asks for, plus boundaries of every rule in sections 4–6.
/// Expected numbers were computed independently (Python, `decimal` + `float`), not read back from this code.
@Suite("Edge cases")
struct EdgeCaseTests {
    let a = ProfileID.A.setup

    // MARK: Amounts

    @Test("$0 costs nothing and fits easily")
    func zeroPrice() throws {
        let e = a.evaluate(Purchase(price: 0))
        #expect(e.price.perPurchaseTotal == 0)
        #expect(try #require(e.timeCost).duration.totalMinutes == 0)
        #expect(e.costPerUse.cost == 0)
        #expect(e.verdict.share == 0)
        #expect(e.verdict.parts.budget == 30)
        #expect(e.verdict.parts.valuePerUse == 20)
        // 30 + 20 + Want 8 + A few days 5 + E 15
        #expect(e.verdict.displayScore == 78)
        #expect(e.verdict.verdict == .worthIt)
        #expect(e.verdict.reasonPart == .part(.budget))
        #expect(e.verdict.reason == .fitsEasily(percent: 0))
        #expect(e.verdict.suggestedWait == .twentyFourHours)
        #expect(e.growth.value(afterYears: 40, in: .future) == 0)
        #expect(e.recommendation == .buildEmergencyFund(apy: dec("0.035"), oneYearInterest: 0, newCushionMonths: dec("1.5")))
    }

    @Test("$9,999,999.99 one-time stays exact and finite")
    func maximumPriceOneTime() throws {
        let e = a.evaluate(Purchase(price: AmountEntry.maximum, kind: .oneTime(usage: .daily, lifespan: .tenYears)))
        #expect(e.price.perPurchaseTotal == dec("10699999.99"))
        let time = try #require(e.timeCost)
        #expect(time.duration.totalMinutes == 37_764_706)
        #expect(time.displayWorkdays == dec("104902.0"))
        #expect(e.verdict.gate == .overBudget)
        #expect(e.verdict.verdict == .skipIt)
        expectDollars(e.growth.value(afterYears: 40, in: .today), "49118590.57", "40y today's $")
        expectDollars(e.growth.value(afterYears: 40, in: .future), "160226698.73", "40y future $")
    }

    @Test("$9,999,999.99 every day stays exact and finite")
    func maximumPriceRepeating() {
        let e = a.evaluate(Purchase(price: AmountEntry.maximum, kind: .repeats(.everyDay)))
        #expect(e.price.annualCost == dec("3905499996.35"))
        expectDollars(e.price.monthlyCost, "325458333.03", "monthly")
        // Relative tolerance: Double carries ~16 significant digits at hundreds of billions.
        let today = e.growth.value(afterYears: 40, in: .today).asDouble
        let future = e.growth.value(afterYears: 40, in: .future).asDouble
        #expect(abs(today - 367_469_626_359.213318) / today < 1e-12)
        #expect(abs(future - 1_198_699_808_595.534424) / future < 1e-12)
    }

    // MARK: Growth assumptions

    @Test("0% return: real dollars shrink, nominal dollars stay flat")
    func zeroReturn() {
        var setup = a
        setup.assumptions.expectedReturn = 0
        let lump = setup.evaluate(Purchase(price: 249, kind: .oneTime(usage: .daily, lifespan: .threeYears)))
        #expect(abs(lump.growth.realRate - -0.029126213592232997) < 1e-15)
        expectDollars(lump.growth.value(afterYears: 10, in: .today), "198.25", "today's $ 10y")
        for years in [10.0, 30, 40] {
            expectDollars(lump.growth.value(afterYears: years, in: .future), "266.43", "future $ \(years)y")
        }

        // Repeating: with no return, the future value is exactly what was put in.
        let repeating = setup.evaluate(Purchase(price: 6, kind: .repeats(.workdays)))
        for years in [10.0, 30, 40] {
            expectDollars(repeating.growth.growth(afterYears: years, in: .future), "0", "future $ growth \(years)y")
            #expect(repeating.growth.growth(afterYears: years, in: .today) < 0)
        }
    }

    @Test("0% inflation: today's and future dollars match")
    func zeroInflation() {
        var setup = a
        setup.assumptions.inflation = 0
        let lump = setup.evaluate(Purchase(price: 249, kind: .oneTime(usage: .daily, lifespan: .threeYears)))
        #expect(abs(lump.growth.realRate - 0.07) < 1e-12)
        expectDollars(lump.growth.value(afterYears: 10, in: .today), "524.11", "today's $ 10y")
        let repeating = setup.evaluate(Purchase(price: 6, kind: .repeats(.workdays)))
        for years in [10.0, 30, 40] {
            #expect(lump.growth.value(afterYears: years, in: .today) == lump.growth.value(afterYears: years, in: .future))
            #expect(repeating.growth.value(afterYears: years, in: .today) == repeating.growth.value(afterYears: years, in: .future))
            // g = 1, so the future view's amount put in is monthlyCost × 12n, the same as today's view.
            #expect(repeating.growth.amountPutIn(afterYears: years, in: .future) == repeating.growth.amountPutIn(afterYears: years, in: .today))
        }
        #expect(repeating.growth.amountPutIn(afterYears: 10, in: .future) == dec("16692.00"))
    }

    @Test("0% return and 0% inflation: realRate = 0 uses monthlyCost × 12n")
    func zeroRealRate() {
        var setup = a
        setup.assumptions.expectedReturn = 0
        setup.assumptions.inflation = 0
        let repeating = setup.evaluate(Purchase(price: 6, kind: .repeats(.workdays)))
        #expect(repeating.growth.realRate == 0)
        #expect(repeating.growth.value(afterYears: 10, in: .today) == dec("16692"))
        #expect(repeating.growth.growth(afterYears: 30, in: .future) == 0)
        let lump = setup.evaluate(Purchase(price: 249))
        #expect(lump.growth.value(afterYears: 40, in: .future) == dec("266.43"))
    }

    // MARK: Budget

    @Test("Spending money exactly 0 counts as ≤ 0")
    func spendingMoneyZero() {
        var setup = a
        setup.profile.monthlyEssentials = 2210
        let want = setup.evaluate(Purchase(price: 20))
        #expect(want.budget.spendingMoney == 0)
        #expect(want.verdict.share == .infinity)
        #expect(want.verdict.parts.budget == 0)
        #expect(want.verdict.gate == .overBudget)
        #expect(want.verdict.reason == .essentialsUseAllTakeHome)
        #expect(want.verdict.suggestedWait == .thirtyDays)

        // A need is never gated by G1; part A explains it with the same sentence.
        let need = setup.evaluate(Purchase(price: 20, necessity: .need))
        #expect(need.verdict.gate == nil)
        #expect(need.verdict.reasonPart == .part(.budget))
        #expect(need.verdict.reason == .essentialsUseAllTakeHome)
    }

    @Test("Salary path divides by hours × 52")
    func salaryPath() {
        let profile = FinancialProfile(payType: .salary, payAmount: 50_000, hoursPerWeek: dec("37.5"), taxRate: dec("0.25"), monthlyEssentials: 2000)
        let budget = Budget(profile)
        expectDollars(budget.grossHourly, "25.64", "gross hourly")
        expectDollars(budget.netHourly, "19.23", "net hourly")
        #expect(budget.monthlyTakeHome.roundedToCents == dec("3125.00"))
        #expect(budget.spendingMoney.roundedToCents == dec("1125.00"))
    }

    @Test("Skipped essentials use 60% of take-home pay")
    func skippedEssentials() {
        var setup = a
        setup.profile.monthlyEssentials = nil
        let budget = Budget(setup.profile)
        #expect(budget.essentialsAreEstimated)
        #expect(budget.monthlyEssentials == 1326)
        #expect(budget.spendingMoney == 884)
        #expect(budget.emergencyMonths?.roundedHalfUp(scale: 1) == dec("1.6"))
    }

    @Test("Essentials of 0: 3 months when there are savings, else 0")
    func zeroEssentials() {
        #expect(Budget.emergencyMonths(savings: 1, essentials: 0) == 3)
        #expect(Budget.emergencyMonths(savings: 0, essentials: 0) == 0)
        #expect(Budget.emergencyMonths(savings: nil, essentials: 0) == nil)
    }

    @Test("High-interest debt starts at 8% APR and needs a balance")
    func debtThreshold() {
        var profile = ProfileID.A.setup.profile
        profile.debtBalance = 500
        profile.debtAPR = dec("0.08")
        #expect(Budget(profile).hasHighInterestDebt)
        profile.debtAPR = dec("0.0799")
        #expect(!Budget(profile).hasHighInterestDebt)
        profile.debtAPR = dec("0.24")
        profile.debtBalance = 0
        #expect(!Budget(profile).hasHighInterestDebt)
    }

    @Test("No pay: no time cost, and the score still works")
    func noPay() {
        let profile = FinancialProfile(payAmount: 0, monthlyEssentials: 0, emergencySavings: 0)
        let e = Evaluation(purchase: Purchase(price: 20, necessity: .need), profile: profile, assumptions: Assumptions())
        #expect(e.timeCost == nil)
        #expect(e.verdict.minutesPerUse == .infinity)
        #expect(e.verdict.parts.valuePerUse == 0)
        #expect(e.verdict.share == .infinity)
        // 0 + 0 + 20 + 5 + E1 0 + E2 10 = 35 → Skip it, raised to Think it over by the need floor.
        #expect(e.verdict.displayScore == 35)
        #expect(e.verdict.gate == .needFloor)
    }

    // MARK: Cost per use

    @Test("1-month lifespan counts 1/12 of a year's uses")
    func oneMonthLifespan() throws {
        let daily = a.evaluate(Purchase(price: 30, kind: .oneTime(usage: .daily, lifespan: .oneMonth)))
        let uses = try #require(daily.costPerUse.totalUses)
        #expect((uses - dec("30.416666666666666666")).magnitude < dec("0.000000000001"))
        #expect(daily.costPerUse.cost.roundedToCents == dec("1.06"))

        // A few times a year for a month is a third of a use, which floors at 1.
        let rare = a.evaluate(Purchase(price: 30, kind: .oneTime(usage: .fewTimesAYear, lifespan: .oneMonth)))
        #expect(rare.costPerUse.totalUses == 1)
        #expect(rare.costPerUse.cost == dec("32.10"))
    }

    @Test("Just once is one use, whatever the lifespan")
    func justOnce() {
        let short = a.evaluate(Purchase(price: 1500, kind: .oneTime(usage: .justOnce, lifespan: .oneMonth)))
        let long = a.evaluate(Purchase(price: 1500, kind: .oneTime(usage: .justOnce, lifespan: .tenYears)))
        #expect(short.costPerUse.totalUses == 1)
        #expect(short.costPerUse == long.costPerUse)
        #expect(short.verdict == long.verdict)
    }

    @Test("Every usage and cadence uses the spec's yearly counts")
    func yearlyCounts() {
        #expect(UsageFrequency.allCases.map(\.usesPerYear) == [365, 156, 52, 12, 4, nil])
        #expect(Cadence.allCases.map(\.purchasesPerYear) == [365, 260, 52, 12, 1])
        #expect(Lifespan.options.map(\.months) == [1, 6, 12, 24, 36, 60, 120])
        #expect(Lifespan.oneMonth.years == Decimal(1) / 12)
        #expect(Lifespan.sixMonths.years == dec("0.5"))
    }

    // MARK: Verdict

    @Test("Not sure scores 12 and is still a non-need")
    func notSure() {
        // 18.4996 + 13.6584 + 12 + 10 + 15 = 69.158 → 69; C (0.6) is the weakest part.
        let e = a.evaluate(Purchase(
            price: dec("168.44"), necessity: .notSure,
            kind: .oneTime(usage: .fewTimesAYear, lifespan: .oneYear), wantedFor: .weeksOrMore
        ))
        #expect(e.price.perPurchaseTotal == dec("180.23"))
        expectPoints(e.verdict.parts.budget, 18.4996, "A")
        expectPoints(e.verdict.parts.valuePerUse, 13.6584, "B")
        #expect(e.verdict.parts.necessity == 12)
        #expect(e.verdict.displayScore == 69)
        #expect(e.verdict.verdict == .thinkItOver)
        #expect(e.verdict.reasonPart == .part(.necessity))
        #expect(e.verdict.reason == .notSureYouNeedIt)

        let overBudget = a.evaluate(Purchase(price: 1000, necessity: .notSure))
        #expect(overBudget.verdict.gate == .overBudget)
        #expect(overBudget.verdict.verdict == .skipIt)
    }

    @Test("A score of exactly 69.5 rounds half-up to 70, Worth it")
    func halfUpScore() {
        let profile = FinancialProfile(payAmount: 20, hoursPerWeek: 30, taxRate: 0, monthlyEssentials: 1400, emergencySavings: 840)
        let e = Evaluation(
            purchase: Purchase(price: dec("7.25"), kind: .repeats(.monthly), wantedFor: .justNow, addsSalesTax: false),
            profile: profile,
            assumptions: Assumptions()
        )
        // A 30 + B 19.5 + C 8 + D 0 + E1 2 + E2 10
        #expect(e.verdict.parts.valuePerUse == 19.5)
        #expect(e.verdict.parts.emergencyFund == 2)
        #expect(e.verdict.score == 69.5)
        #expect(e.verdict.displayScore == 70)
        #expect(e.verdict.verdict == .worthIt)
        // G3 needs share > 0.10; this is 0.6%.
        #expect(e.verdict.gate == nil)
        #expect(e.verdict.reason == .fitsEasily(percent: 1))
    }

    @Test("Ties go in the order A, B, C, D, E")
    func tieOrder() {
        // A = 12 (0.4 of 30) ties C = 8 (0.4 of 20): A comes first.
        let aTiesC = a.evaluate(Purchase(
            price: dec("259.20"), kind: .oneTime(usage: .daily, lifespan: .threeYears),
            wantedFor: .weeksOrMore, addsSalesTax: false
        ))
        #expect(aTiesC.verdict.displayScore == 65)
        #expect(aTiesC.verdict.reasonPart == .part(.budget))
        #expect(aTiesC.verdict.reason == .shareOfSpendingMoney(percent: 32))

        // B = 8 (292 min of work per use, 0.4 of 20) ties C = 8: B comes first.
        let profile = FinancialProfile(payAmount: 15, hoursPerWeek: 40, taxRate: 0, monthlyEssentials: 1400, emergencySavings: 2100)
        let bTiesC = Evaluation(
            purchase: Purchase(price: 73, kind: .oneTime(usage: .justOnce, lifespan: .twoYears), addsSalesTax: false),
            profile: profile,
            assumptions: Assumptions()
        )
        #expect(bTiesC.verdict.parts.valuePerUse == 8)
        #expect(bTiesC.verdict.verdict == .thinkItOver)
        #expect(bTiesC.verdict.reasonPart == .part(.valuePerUse))
        #expect(bTiesC.verdict.reason == .workPerUse(WorkDuration(totalMinutes: 292)))

        // Worth it with A, B, and D all full: A comes first.
        #expect(ProfileID.S.setup.evaluate(Purchase(price: 60, kind: .oneTime(usage: .daily, lifespan: .twoYears), wantedFor: .weeksOrMore)).verdict.reasonPart == .part(.budget))
    }

    @Test("Float noise never breaks a tie or a half")
    func floatNoise() {
        // 12.000000000000002 is 0.4 of 30 plus noise; it must still tie C's 0.4 and win the tie-break.
        let noisy = ScoreParts(budget: 12.000000000000002, valuePerUse: 20, necessity: 8, impulse: 10, emergencyFund: 5, noHighInterestDebt: 10)
        #expect(VerdictResult.explainingPart(for: .thinkItOver, parts: noisy) == .budget)
        #expect(Int(Scoring.denoised(69.49999999999999).rounded(.toNearestOrAwayFromZero)) == 70)
        #expect(Int(Scoring.denoised(69.4999).rounded(.toNearestOrAwayFromZero)) == 69)
    }

    @Test("G1 needs share above 1.0, not equal to it")
    func overBudgetBoundary() {
        let atLimit = a.evaluate(Purchase(price: 810, kind: .oneTime(usage: .daily, lifespan: .threeYears), wantedFor: .weeksOrMore, addsSalesTax: false))
        #expect(atLimit.verdict.share == 1)
        #expect(atLimit.verdict.gate == nil)
        #expect(atLimit.verdict.suggestedWait == .thirtyDays)
        let over = a.evaluate(Purchase(price: dec("810.01"), kind: .oneTime(usage: .daily, lifespan: .threeYears), wantedFor: .weeksOrMore, addsSalesTax: false))
        #expect(over.verdict.gate == .overBudget)
    }

    @Test("G2 is recorded before G3 when both would cap")
    func debtBeforeCushion() {
        var setup = ProfileID.C.setup
        setup.profile.debtBalance = 3000
        setup.profile.debtAPR = dec("0.24")
        let e = setup.evaluate(Purchase(
            price: dec("81.08"), necessity: .notSure, kind: .oneTime(usage: .daily, lifespan: .threeYears),
            wantedFor: .weeksOrMore, addsSalesTax: false
        ))
        // 26.660 + 20 + 12 + 10 + 1.667 + 0 = 70.327 → 70, Worth it before gates.
        #expect(e.verdict.displayScore == 70)
        #expect(e.verdict.baseVerdict == .worthIt)
        #expect(e.verdict.verdict == .thinkItOver)
        #expect(e.verdict.gate == .debtFirst)
        #expect(e.recommendation.step == .highInterestDebt)
    }

    @Test("G3 needs a known cushion under 1 month and share above 0.10")
    func thinCushionBoundaries() {
        // Unknown savings never trigger G3.
        var unknown = ProfileID.C.setup
        unknown.profile.emergencySavings = nil
        let purchase = Purchase(price: 90, kind: .oneTime(usage: .daily, lifespan: .twoYears), wantedFor: .weeksOrMore)
        #expect(unknown.evaluate(purchase).verdict.gate == nil)
        // Share of exactly 0.10 doesn't trigger it either.
        let atShare = ProfileID.C.setup.evaluate(Purchase(price: 81, kind: .oneTime(usage: .daily, lifespan: .twoYears), wantedFor: .weeksOrMore, addsSalesTax: false))
        #expect(atShare.verdict.share == 0.1)
        #expect(atShare.verdict.gate == nil)
        #expect(atShare.verdict.suggestedWait == .seventyTwoHours)
    }

    @Test("G4 is recorded only when it raises the verdict")
    func needFloor() {
        let worthIt = ProfileID.S.setup.evaluate(Purchase(price: 60, necessity: .need, kind: .oneTime(usage: .daily, lifespan: .twoYears)))
        #expect(worthIt.verdict.verdict == .worthIt)
        #expect(worthIt.verdict.gate == nil)
        #expect(worthIt.verdict.reason == .fitsEasily(percent: 4))
    }

    @Test("Suggested wait boundaries")
    func waitBoundaries() {
        #expect(SuggestedWait(share: 0.0999) == .twentyFourHours)
        #expect(SuggestedWait(share: 0.10) == .seventyTwoHours)
        #expect(SuggestedWait(share: 0.50) == .seventyTwoHours)
        #expect(SuggestedWait(share: 0.5001) == .thirtyDays)
        #expect(SuggestedWait(share: .infinity) == .thirtyDays)
        #expect(SuggestedWait.seventyTwoHours.duration == 259_200)
        #expect(SuggestedWait.thirtyDays.hours == 720)
    }

    @Test("Verdict thresholds: 70 Worth it, 45–69 Think it over, under 45 Skip it")
    func thresholds() {
        #expect(Verdict(displayScore: 100) == .worthIt)
        #expect(Verdict(displayScore: 70) == .worthIt)
        #expect(Verdict(displayScore: 69) == .thinkItOver)
        #expect(Verdict(displayScore: 45) == .thinkItOver)
        #expect(Verdict(displayScore: 44) == .skipIt)
        #expect(Verdict.skipIt < .thinkItOver && Verdict.thinkItOver < .worthIt)
    }

    @Test("Safety-net sentences")
    func safetyNetSentences() {
        // Strength: a full cushion is "solid".
        let solid = ProfileID.D.setup.evaluate(Purchase(price: 30, kind: .oneTime(usage: .daily, lifespan: .twoYears), wantedFor: .weeksOrMore))
        #expect(solid.verdict.verdict == .worthIt)
        #expect(ReasonSentence(for: .part(.safetyNet), verdict: .worthIt, purchase: solid.purchase, budget: solid.budget, costPerUse: solid.costPerUse, share: nil) == .safetyNetSolid)
        // Weakness: the cushion in months, the debt, or a prompt to add savings.
        let short = ProfileID.A.setup.evaluate(Purchase(price: 30))
        #expect(ReasonSentence(for: .part(.safetyNet), verdict: .thinkItOver, purchase: short.purchase, budget: short.budget, costPerUse: short.costPerUse, share: nil) == .emergencyFundShort(months: dec("1.5")))
        #expect(ReasonSentence(for: .part(.safetyNet), verdict: .worthIt, purchase: short.purchase, budget: short.budget, costPerUse: short.costPerUse, share: nil) == .cushionInPlace(months: dec("1.5")))
        let debt = ProfileID.B.setup.evaluate(Purchase(price: 30))
        #expect(ReasonSentence(for: .part(.safetyNet), verdict: .thinkItOver, purchase: debt.purchase, budget: debt.budget, costPerUse: debt.costPerUse, share: nil) == .carryingHighInterestDebt(aprPercent: 24))
        let unknown = ProfileID.S.setup.evaluate(Purchase(price: 30))
        #expect(ReasonSentence(for: .part(.safetyNet), verdict: .thinkItOver, purchase: unknown.purchase, budget: unknown.budget, costPerUse: unknown.costPerUse, share: nil) == .emergencyFundUnknown)
    }

    @Test("Impulse and value sentences")
    func impulseAndValueSentences() {
        func sentence(_ part: ScorePart, _ verdict: Verdict, _ purchase: Purchase) -> ReasonSentence {
            let e = a.evaluate(purchase)
            return ReasonSentence(for: .part(part), verdict: verdict, purchase: purchase, budget: e.budget, costPerUse: e.costPerUse, share: nil)
        }
        #expect(sentence(.impulse, .skipIt, Purchase(price: 10, wantedFor: .justNow)) == .justSawIt)
        #expect(sentence(.impulse, .thinkItOver, Purchase(price: 10, wantedFor: .aFewDays)) == .wantedAFewDays)
        #expect(sentence(.impulse, .worthIt, Purchase(price: 10, wantedFor: .weeksOrMore)) == .wantedForWeeks)
        #expect(sentence(.necessity, .worthIt, Purchase(price: 10, necessity: .need)) == .youNeedIt)
        // $121.50 + 7% is $130.005, which a register rounds up to $130.01.
        // Used once at $17/hr, that's 458.86 min: 7 hr 39 min of work per use.
        let once = Purchase(price: dec("121.50"), kind: .oneTime(usage: .justOnce, lifespan: .oneYear))
        #expect(sentence(.valuePerUse, .thinkItOver, once) == .workPerUse(WorkDuration(totalMinutes: 459)))
        #expect(sentence(.valuePerUse, .worthIt, once) == .greatValuePerUse(cost: dec("130.01")))
    }

    // MARK: Do this instead

    @Test("Order of operations: debt, emergency fund, match, invest")
    func recommendationOrder() {
        // Debt comes first even when savings are unknown.
        var debtUnknown = ProfileID.S.setup
        debtUnknown.profile.debtBalance = 1000
        debtUnknown.profile.debtAPR = dec("0.2")
        #expect(debtUnknown.evaluate(Purchase(price: 100)).recommendation.step == .highInterestDebt)
        // Under 3 months beats an unclaimed match.
        var thinWithMatch = ProfileID.A.setup
        thinWithMatch.profile.unclaimedMatchRate = 1
        #expect(thinWithMatch.evaluate(Purchase(price: 100)).recommendation.step == .emergencyFund)
        // A 100% match doubles the money.
        var fullMatch = ProfileID.D.setup
        fullMatch.profile.unclaimedMatchRate = 1
        #expect(fullMatch.evaluate(Purchase(price: 100)).recommendation == .getEmployerMatch(matchRate: 1, instantMatch: dec("107")))
    }

    @Test("Invest without an age uses 30 years; with repeats, the monthly formula")
    func investFallbacks() {
        var noAge = ProfileID.D.setup
        noAge.profile.age = nil
        let lump = noAge.evaluate(Purchase(price: 249, kind: .oneTime(usage: .daily, lifespan: .threeYears)))
        #expect(lump.growth.horizons == [10, 30])
        guard case .investInRothIRA(let value, let years, let isAtRetirement) = lump.recommendation else {
            Issue.record("expected the invest step")
            return
        }
        expectDollars(value, "835.56", "30-year value")
        #expect(years == 30)
        #expect(!isAtRetirement)

        let repeating = ProfileID.D.setup.evaluate(Purchase(price: 6, kind: .repeats(.workdays)))
        expectDollars(repeating.recommendation.figure, "157055.51", "repeating value at retirement")
        #expect(repeating.recommendation.figureIsProjection)
    }

    @Test("Automate it: $139.10 a month → $93,439 in 30 years")
    func automatePlan() throws {
        let plan = try #require(ProfileID.A.setup.evaluate(Purchase(price: 6, kind: .repeats(.workdays))).automate)
        #expect(plan.monthlyAmount == dec("139.1"))
        #expect(plan.years == 30)
        #expect(plan.valueToday.roundedToDollars == 93_439)
        #expect(ProfileID.A.setup.evaluate(Purchase(price: 6)).automate == nil)
    }

    // MARK: Growth details

    @Test("Horizons and chart range follow age and retirement age")
    func horizons() {
        var late = ProfileID.A.setup
        late.profile.age = 60
        let lateGrowth = late.evaluate(Purchase(price: 100)).growth
        #expect(lateGrowth.horizons == [10, 30, 5])
        #expect(lateGrowth.chartYears == 0...30)
        #expect(lateGrowth.headlineYears == 5)

        late.profile.age = 65
        #expect(late.evaluate(Purchase(price: 100)).growth.horizons == [10, 30])
    }

    @Test("Chart points start at what was put in")
    func chartPoints() throws {
        let lump = ProfileID.A.setup.evaluate(Purchase(price: 249)).growth.points(in: .today)
        #expect(lump.count == 41)
        #expect(lump.first?.value == dec("266.43"))
        #expect(lump.first?.growth == 0)

        let monthly = ProfileID.A.setup.evaluate(Purchase(price: 6, kind: .repeats(.workdays))).growth.points(in: .future)
        #expect(monthly.first?.value == 0)
        #expect(monthly.first?.amountPutIn == 0)
        let tenth = try #require(monthly.first { $0.year == 10 })
        expectDollars(tenth.value, "27261.35", "future $ 10y")
        expectDollars(tenth.amountPutIn, "19445.06", "put in, future $ 10y")
    }

    @Test("Grown since you skipped it uses n = days ÷ 365.25")
    func skippedGrowth() {
        let skipped = Date(timeIntervalSinceReferenceDate: 0)
        let oneYearLater = skipped.addingTimeInterval(365.25 * 86_400)
        #expect(SkippedGrowth.years(from: skipped, to: oneYearLater) == 1)
        expectDollars(SkippedGrowth.valueNow(of: 100, skippedAt: skipped, now: oneYearLater, assumptions: ProfileID.A.setup.assumptions), "103.88", "1 year")
        #expect(SkippedGrowth.years(from: oneYearLater, to: skipped) == 0)
        #expect(SkippedGrowth.valueNow(of: 100, skippedAt: skipped, now: skipped, assumptions: ProfileID.A.setup.assumptions) == 100)
    }
}
