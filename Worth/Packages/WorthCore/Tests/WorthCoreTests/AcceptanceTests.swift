import Foundation
import Testing
@testable import WorthCore

/// Section 7 of docs/SPEC.md, T1–T12, value for value.
struct AcceptanceCase: Sendable, CustomTestStringConvertible {
    enum DoInstead: Sendable {
        case emergencyFund(interest: String, cushion: String?)
        case payDebt(interestAvoided: String)
        case employerMatch(instantMatch: String)
        case invest(valueAtRetirement: String)
    }

    let name: String
    let profile: ProfileID
    let purchase: Purchase

    // Price, time, value
    let total: String
    var annual: String?
    var monthly: String?
    let minutes: Int
    let hoursAndMinutes: (hours: Int, minutes: Int)
    let workdays: String
    let uses: String?
    let costPerUse: String
    /// `nil` means ∞.
    let share: Double?

    // Verdict
    /// A, B, C, D, E1, E2
    let parts: [Double]
    let score: Double
    let displayScore: Int
    let baseVerdict: Verdict
    let verdict: Verdict
    let gate: Gate?
    let reasonPart: String
    let reason: ReasonSentence
    let wait: SuggestedWait

    // Growth at 10, 30, and 40 years
    let today: [String]
    let future: [String]
    var putInToday: [String]?
    var putInFuture: [String]?

    let doInstead: DoInstead

    var testDescription: String { name }
}

extension AcceptanceCase {
    static let all: [AcceptanceCase] = [
        AcceptanceCase(
            name: "T1", profile: .A,
            purchase: Purchase(price: 249, necessity: .want, kind: .oneTime(usage: .daily, lifespan: .threeYears), wantedFor: .weeksOrMore),
            total: "266.43", minutes: 940, hoursAndMinutes: (15, 40), workdays: "2.6", uses: "1095", costPerUse: "0.24", share: 0.3289,
            parts: [11.405, 20.000, 8, 10, 5.000, 10], score: 64.405, displayScore: 64,
            baseVerdict: .thinkItOver, verdict: .thinkItOver, gate: nil, reasonPart: "A",
            reason: .shareOfSpendingMoney(percent: 33), wait: .seventyTwoHours,
            today: ["389.99", "835.56", "1223.05"], future: ["524.11", "2028.13", "3989.64"],
            doInstead: .emergencyFund(interest: "9.33", cushion: "1.7")
        ),
        AcceptanceCase(
            name: "T2", profile: .A,
            purchase: Purchase(price: 1200, necessity: .want, kind: .oneTime(usage: .weekly, lifespan: .fiveYears), wantedFor: .justNow),
            total: "1284.00", minutes: 4532, hoursAndMinutes: (75, 32), workdays: "12.6", uses: "260", costPerUse: "4.94", share: 1.5852,
            parts: [0.000, 19.684, 8, 0, 5.000, 10], score: 42.684, displayScore: 43,
            baseVerdict: .skipIt, verdict: .skipIt, gate: .overBudget, reasonPart: "G1",
            reason: .costsMoreThanAMonthOfSpending(spendingMoney: 810), wait: .thirtyDays,
            today: ["1879.45", "4026.81", "5894.23"], future: ["2525.82", "9774.14", "19227.20"],
            doInstead: .emergencyFund(interest: "44.94", cushion: "2.4")
        ),
        AcceptanceCase(
            name: "T3", profile: .A,
            purchase: Purchase(price: 6, necessity: .want, kind: .repeats(.workdays), wantedFor: .aFewDays),
            total: "6.42", annual: "1669.20", monthly: "139.10",
            minutes: 5891, hoursAndMinutes: (98, 11), workdays: "16.4", uses: nil, costPerUse: "6.42", share: 0.1717,
            parts: [21.885, 19.461, 8, 5, 5.000, 10], score: 69.346, displayScore: 69,
            baseVerdict: .thinkItOver, verdict: .thinkItOver, gate: nil, reasonPart: "C",
            reason: .wantNotNeed, wait: .seventyTwoHours,
            today: ["20285.00", "93438.73", "157055.51"], future: ["27261.35", "226800.32", "512321.01"],
            putInToday: ["16692.00", "50076.00", "66768.00"], putInFuture: ["19445.06", "80697.52", "127895.77"],
            doInstead: .emergencyFund(interest: "0.22", cushion: "1.5")
        ),
        AcceptanceCase(
            name: "T4", profile: .B,
            purchase: Purchase(price: 100, necessity: .want, kind: .oneTime(usage: .daily, lifespan: .twoYears), wantedFor: .weeksOrMore),
            total: "107.00", minutes: 378, hoursAndMinutes: (6, 18), workdays: "1.0", uses: "730", costPerUse: "0.15", share: 0.1321,
            parts: [24.527, 20.000, 8, 10, 10.000, 0], score: 72.527, displayScore: 73,
            baseVerdict: .worthIt, verdict: .thinkItOver, gate: .debtFirst, reasonPart: "G2",
            reason: .payDownDebtFirst(aprPercent: 24), wait: .seventyTwoHours,
            today: ["156.62", "335.57", "491.19"], future: ["210.49", "814.51", "1602.27"],
            doInstead: .payDebt(interestAvoided: "28.70")
        ),
        AcceptanceCase(
            name: "T5", profile: .A,
            purchase: Purchase(price: 900, necessity: .need, kind: .oneTime(usage: .daily, lifespan: .years(4)), wantedFor: .aFewDays),
            total: "963.00", minutes: 3399, hoursAndMinutes: (56, 39), workdays: "9.4", uses: "1460", costPerUse: "0.66", share: 1.1889,
            parts: [0.000, 20.000, 20, 5, 5.000, 10], score: 60.000, displayScore: 60,
            baseVerdict: .thinkItOver, verdict: .thinkItOver, gate: nil, reasonPart: "A",
            reason: .shareOfSpendingMoney(percent: 119), wait: .thirtyDays,
            today: ["1409.59", "3020.11", "4420.67"], future: ["1894.37", "7330.60", "14420.40"],
            doInstead: .emergencyFund(interest: "33.71", cushion: "2.2")
        ),
        AcceptanceCase(
            name: "T6", profile: .A,
            purchase: Purchase(price: 1500, necessity: .need, kind: .oneTime(usage: .justOnce, lifespan: .twoYears), wantedFor: .justNow),
            total: "1605.00", minutes: 5665, hoursAndMinutes: (94, 25), workdays: "15.7", uses: "1", costPerUse: "1605.00", share: 1.9815,
            parts: [0.000, 0.000, 20, 0, 5.000, 10], score: 35.000, displayScore: 35,
            baseVerdict: .skipIt, verdict: .thinkItOver, gate: .needFloor, reasonPart: "G4",
            reason: .needItShopAround, wait: .thirtyDays,
            today: ["2349.31", "5033.52", "7367.79"], future: ["3157.28", "12217.67", "24034.00"],
            doInstead: .emergencyFund(interest: "56.18", cushion: "2.6")
        ),
        AcceptanceCase(
            name: "T7", profile: .S,
            purchase: Purchase(price: 500, necessity: .want, kind: .oneTime(usage: .weekly, lifespan: .twoYears), wantedFor: .aFewDays),
            total: "500.00", minutes: 1250, hoursAndMinutes: (20, 50), workdays: "2.6", uses: "104", costPerUse: "4.81", share: 0.3012,
            parts: [13.253, 19.914, 8, 5, 5.000, 10], score: 61.167, displayScore: 61,
            baseVerdict: .thinkItOver, verdict: .thinkItOver, gate: nil, reasonPart: "C",
            reason: .wantNotNeed, wait: .seventyTwoHours,
            today: ["731.87", "1568.07", "2295.26"], future: ["983.58", "3806.13", "7487.23"],
            doInstead: .emergencyFund(interest: "17.50", cushion: nil)
        ),
        AcceptanceCase(
            name: "T8", profile: .S,
            purchase: Purchase(price: 60, necessity: .want, kind: .oneTime(usage: .daily, lifespan: .twoYears), wantedFor: .weeksOrMore),
            total: "60.00", minutes: 150, hoursAndMinutes: (2, 30), workdays: "0.3", uses: "730", costPerUse: "0.08", share: 0.0361,
            parts: [30.000, 20.000, 8, 10, 5.000, 10], score: 83.000, displayScore: 83,
            baseVerdict: .worthIt, verdict: .worthIt, gate: nil, reasonPart: "A",
            reason: .fitsEasily(percent: 4), wait: .twentyFourHours,
            today: ["87.82", "188.17", "275.43"], future: ["118.03", "456.74", "898.47"],
            doInstead: .emergencyFund(interest: "2.10", cushion: nil)
        ),
        AcceptanceCase(
            name: "T9", profile: .C,
            purchase: Purchase(price: 90, necessity: .want, kind: .oneTime(usage: .daily, lifespan: .twoYears), wantedFor: .weeksOrMore),
            total: "96.30", minutes: 340, hoursAndMinutes: (5, 40), workdays: "0.9", uses: "730", costPerUse: "0.13", share: 0.1189,
            parts: [25.407, 20.000, 8, 10, 1.667, 10], score: 75.074, displayScore: 75,
            baseVerdict: .worthIt, verdict: .thinkItOver, gate: .thinCushion, reasonPart: "G3",
            reason: .buildEmergencyFundFirst(months: dec("0.5")), wait: .seventyTwoHours,
            today: ["140.96", "302.01", "442.07"], future: ["189.44", "733.06", "1442.04"],
            doInstead: .emergencyFund(interest: "3.37", cushion: "0.6")
        ),
        AcceptanceCase(
            name: "T10", profile: .Z,
            purchase: Purchase(price: 20, necessity: .want, kind: .oneTime(usage: .weekly, lifespan: .oneYear), wantedFor: .justNow),
            total: "21.40", minutes: 76, hoursAndMinutes: (1, 16), workdays: "0.2", uses: "52", costPerUse: "0.41", share: nil,
            parts: [0.000, 20.000, 8, 0, 3.043, 10], score: 41.043, displayScore: 41,
            baseVerdict: .skipIt, verdict: .skipIt, gate: .overBudget, reasonPart: "G1",
            reason: .essentialsUseAllTakeHome, wait: .thirtyDays,
            today: ["31.32", "67.11", "98.24"], future: ["42.10", "162.90", "320.45"],
            doInstead: .emergencyFund(interest: "0.75", cushion: "0.9")
        ),
        AcceptanceCase(
            name: "T11", profile: .D,
            purchase: Purchase(price: 249, necessity: .want, kind: .oneTime(usage: .daily, lifespan: .threeYears), wantedFor: .weeksOrMore),
            total: "266.43", minutes: 940, hoursAndMinutes: (15, 40), workdays: "2.6", uses: "1095", costPerUse: "0.24", share: 0.3289,
            parts: [11.405, 20.000, 8, 10, 10.000, 10], score: 69.405, displayScore: 69,
            baseVerdict: .thinkItOver, verdict: .thinkItOver, gate: nil, reasonPart: "A",
            reason: .shareOfSpendingMoney(percent: 33), wait: .seventyTwoHours,
            today: ["389.99", "835.56", "1223.05"], future: ["524.11", "2028.13", "3989.64"],
            doInstead: .invest(valueAtRetirement: "1223.05")
        ),
        AcceptanceCase(
            name: "T12", profile: .M,
            purchase: Purchase(price: 249, necessity: .want, kind: .oneTime(usage: .daily, lifespan: .threeYears), wantedFor: .weeksOrMore),
            total: "266.43", minutes: 940, hoursAndMinutes: (15, 40), workdays: "2.6", uses: "1095", costPerUse: "0.24", share: 0.3289,
            parts: [11.405, 20.000, 8, 10, 10.000, 10], score: 69.405, displayScore: 69,
            baseVerdict: .thinkItOver, verdict: .thinkItOver, gate: nil, reasonPart: "A",
            reason: .shareOfSpendingMoney(percent: 33), wait: .seventyTwoHours,
            today: ["389.99", "835.56", "1223.05"], future: ["524.11", "2028.13", "3989.64"],
            doInstead: .employerMatch(instantMatch: "133.22")
        ),
    ]
}

@Suite("Section 7 acceptance tests")
struct AcceptanceTests {
    @Test("Profiles: pay, budget, and real rate")
    func profiles() {
        let a = Budget(ProfileID.A.setup.profile)
        expectDollars(a.netHourly, "17.00", "A netHourly")
        expectDollars(a.monthlyTakeHome, "2210.00", "A take-home")
        expectDollars(a.spendingMoney, "810.00", "A spending money")
        #expect(a.emergencyMonths == dec("1.5"))
        #expect(!a.hasHighInterestDebt)
        #expect(abs(ProfileID.A.setup.assumptions.realRate - 0.0388349515) < 1e-10)

        let s = Budget(ProfileID.S.setup.profile)
        expectDollars(s.netHourly, "24.00", "S netHourly")
        expectDollars(s.monthlyTakeHome, "4160.00", "S take-home")
        expectDollars(s.spendingMoney, "1660.00", "S spending money")
        #expect(s.emergencyMonths == nil)

        expectDollars(Budget(ProfileID.Z.setup.profile).spendingMoney, "-90.00", "Z spending money")
        #expect(Budget(ProfileID.B.setup.profile).hasHighInterestDebt)
        #expect(Budget(ProfileID.C.setup.profile).emergencyMonths == dec("0.5"))
        #expect(Budget(ProfileID.D.setup.profile).emergencyMonths == 3)
    }

    @Test("Price", arguments: AcceptanceCase.all)
    func price(_ c: AcceptanceCase) {
        let e = c.profile.setup.evaluate(c.purchase)
        expectDollars(e.price.perPurchaseTotal, c.total, "\(c.name) total")
        #expect(e.price.perPurchaseTotal == dec(c.total), "\(c.name) total is rounded to cents like a store")
        if let annual = c.annual {
            #expect(e.price.annualCost == dec(annual), "\(c.name) annual")
        } else {
            #expect(e.price.annualCost == nil)
        }
        if let monthly = c.monthly {
            expectDollars(e.price.monthlyCost, monthly, "\(c.name) monthly")
        } else {
            #expect(e.price.monthlyCost == e.price.perPurchaseTotal)
        }
    }

    @Test("Time cost", arguments: AcceptanceCase.all)
    func timeCost(_ c: AcceptanceCase) throws {
        let time = try #require(c.profile.setup.evaluate(c.purchase).timeCost)
        #expect(time.duration.totalMinutes == c.minutes, "\(c.name) minutes")
        #expect(time.duration.hours == c.hoursAndMinutes.hours, "\(c.name) hours part")
        #expect(time.duration.minutes == c.hoursAndMinutes.minutes, "\(c.name) minutes part")
        #expect(time.displayWorkdays == dec(c.workdays), "\(c.name) workdays")
        #expect(time.isPerYear == c.purchase.kind.isRepeating)
    }

    @Test("Cost per use", arguments: AcceptanceCase.all)
    func costPerUse(_ c: AcceptanceCase) {
        let e = c.profile.setup.evaluate(c.purchase)
        #expect(e.costPerUse.totalUses == c.uses.map(dec), "\(c.name) uses")
        expectDollars(e.costPerUse.cost, c.costPerUse, "\(c.name) cost per use")
        #expect(e.costPerUse.cost.roundedToCents == dec(c.costPerUse), "\(c.name) cost per use, displayed")
    }

    @Test("Score parts and share", arguments: AcceptanceCase.all)
    func parts(_ c: AcceptanceCase) {
        let v = c.profile.setup.evaluate(c.purchase).verdict
        if let share = c.share {
            #expect(abs(v.share - share) < 0.00005, "\(c.name) share \(v.share)")
        } else {
            #expect(v.share == .infinity, "\(c.name) share is ∞")
        }
        expectPoints(v.parts.budget, c.parts[0], "\(c.name) A")
        expectPoints(v.parts.valuePerUse, c.parts[1], "\(c.name) B")
        expectPoints(v.parts.necessity, c.parts[2], "\(c.name) C")
        expectPoints(v.parts.impulse, c.parts[3], "\(c.name) D")
        expectPoints(v.parts.emergencyFund, c.parts[4], "\(c.name) E1")
        expectPoints(v.parts.noHighInterestDebt, c.parts[5], "\(c.name) E2")
        expectPoints(v.score, c.score, "\(c.name) score")
    }

    @Test("Verdict, gate, reason, and wait", arguments: AcceptanceCase.all)
    func verdict(_ c: AcceptanceCase) {
        let v = c.profile.setup.evaluate(c.purchase).verdict
        #expect(v.displayScore == c.displayScore, "\(c.name) displayScore")
        #expect(v.baseVerdict == c.baseVerdict, "\(c.name) base verdict")
        #expect(v.verdict == c.verdict, "\(c.name) verdict")
        #expect(v.gate == c.gate, "\(c.name) gate")
        #expect(v.reasonPart.code == c.reasonPart, "\(c.name) reason part")
        #expect(v.reason == c.reason, "\(c.name) reason sentence")
        #expect(v.suggestedWait == c.wait, "\(c.name) suggested wait")
    }

    @Test("Growth if invested", arguments: AcceptanceCase.all)
    func growth(_ c: AcceptanceCase) {
        let growth = c.profile.setup.evaluate(c.purchase).growth
        #expect(growth.horizons == [10, 30, 40], "\(c.name) horizons")
        #expect(growth.chartYears == 0...40)
        for (index, years) in growth.horizons.enumerated() {
            expectDollars(growth.value(afterYears: Double(years), in: .today), c.today[index], "\(c.name) today's $ \(years)y")
            expectDollars(growth.value(afterYears: Double(years), in: .future), c.future[index], "\(c.name) future $ \(years)y")
            if let putIn = c.putInToday {
                expectDollars(growth.amountPutIn(afterYears: Double(years), in: .today), putIn[index], "\(c.name) put in, today's $ \(years)y")
            }
            if let putIn = c.putInFuture {
                expectDollars(growth.amountPutIn(afterYears: Double(years), in: .future), putIn[index], "\(c.name) put in, future $ \(years)y")
            }
        }
    }

    @Test("Do this instead", arguments: AcceptanceCase.all)
    func doInstead(_ c: AcceptanceCase) {
        let recommendation = c.profile.setup.evaluate(c.purchase).recommendation
        switch c.doInstead {
        case .emergencyFund(let interest, let cushion):
            guard case .buildEmergencyFund(let apy, let oneYearInterest, let newCushion) = recommendation else {
                Issue.record("\(c.name): expected the emergency fund step, got \(recommendation)")
                return
            }
            #expect(apy == dec("0.035"))
            expectDollars(oneYearInterest, interest, "\(c.name) 1-yr interest")
            #expect(oneYearInterest.roundedToCents == dec(interest), "\(c.name) 1-yr interest, displayed")
            #expect(newCushion?.roundedHalfUp(scale: 1) == cushion.map(dec), "\(c.name) new cushion")
        case .payDebt(let interestAvoided):
            guard case .payDownDebt(let apr, let avoided) = recommendation else {
                Issue.record("\(c.name): expected the debt step, got \(recommendation)")
                return
            }
            #expect(apr == dec("0.24"))
            expectDollars(avoided, interestAvoided, "\(c.name) interest avoided")
            #expect(avoided.roundedToCents == dec(interestAvoided), "\(c.name) interest avoided, displayed")
        case .employerMatch(let instantMatch):
            guard case .getEmployerMatch(let rate, let match) = recommendation else {
                Issue.record("\(c.name): expected the 401(k) match step, got \(recommendation)")
                return
            }
            #expect(rate == dec("0.5"))
            expectDollars(match, instantMatch, "\(c.name) instant match")
            #expect(match.roundedToCents == dec(instantMatch), "\(c.name) instant match, displayed")
        case .invest(let valueAtRetirement):
            guard case .investInRothIRA(let value, let years, let isAtRetirement) = recommendation else {
                Issue.record("\(c.name): expected the invest step, got \(recommendation)")
                return
            }
            expectDollars(value, valueAtRetirement, "\(c.name) value at retirement")
            #expect(years == 40)
            #expect(isAtRetirement)
        }
    }
}
