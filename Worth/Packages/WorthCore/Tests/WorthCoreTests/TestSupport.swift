import Foundation
import Testing
@testable import WorthCore

/// Decimal from a string literal, so test values never pass through `Double`.
func dec(_ string: String) -> Decimal {
    guard let value = Decimal(string: string) else {
        preconditionFailure("Not a decimal: \(string)")
    }
    return value
}

/// A profile plus the assumptions that go with it.
struct Setup: Sendable {
    var profile: FinancialProfile
    var assumptions: Assumptions

    func evaluate(_ purchase: Purchase) -> Evaluation {
        Evaluation(purchase: purchase, profile: profile, assumptions: assumptions)
    }
}

/// The section 7 profiles. Every one: 7% return, 3% inflation, age 25, retirement at 65,
/// savings APY 3.5%, no 401(k) match unless stated.
enum ProfileID: String, Sendable, CaseIterable {
    case A, B, C, D, M, S, Z

    var setup: Setup {
        switch self {
        case .A:
            Setup(
                profile: FinancialProfile(
                    payType: .hourly,
                    payAmount: 20,
                    hoursPerWeek: 30,
                    taxRate: dec("0.15"),
                    monthlyEssentials: 1400,
                    emergencySavings: 2100,
                    age: 25,
                    retirementAge: 65
                ),
                assumptions: Self.assumptions(salesTax: dec("0.07"))
            )
        case .B:
            ProfileID.A.setup.with {
                $0.profile.emergencySavings = 4200
                $0.profile.debtBalance = 3000
                $0.profile.debtAPR = dec("0.24")
            }
        case .C:
            ProfileID.A.setup.with { $0.profile.emergencySavings = 700 }
        case .D:
            ProfileID.A.setup.with { $0.profile.emergencySavings = 4200 }
        case .M:
            ProfileID.D.setup.with { $0.profile.unclaimedMatchRate = dec("0.5") }
        case .S:
            Setup(
                profile: FinancialProfile(
                    payType: .salary,
                    payAmount: 62400,
                    hoursPerWeek: 40,
                    taxRate: dec("0.20"),
                    monthlyEssentials: 2500,
                    emergencySavings: nil,
                    age: 25,
                    retirementAge: 65
                ),
                assumptions: Self.assumptions(salesTax: 0)
            )
        case .Z:
            ProfileID.A.setup.with { $0.profile.monthlyEssentials = 2300 }
        }
    }

    private static func assumptions(salesTax: Decimal) -> Assumptions {
        Assumptions(expectedReturn: dec("0.07"), inflation: dec("0.03"), salesTaxRate: salesTax, savingsAPY: dec("0.035"))
    }
}

extension Setup {
    func with(_ change: (inout Setup) -> Void) -> Setup {
        var copy = self
        change(&copy)
        return copy
    }
}

// MARK: - Tolerances from section 7: ±$0.01 for dollars, ±0.001 for part scores.

func expectDollars(
    _ actual: Decimal?,
    _ expected: String,
    _ label: String,
    sourceLocation: SourceLocation = #_sourceLocation
) {
    guard let actual else {
        Issue.record("\(label): no value, expected \(expected)", sourceLocation: sourceLocation)
        return
    }
    let difference = (actual - dec(expected)).magnitude
    #expect(difference <= dec("0.01"), "\(label): got \(actual), expected \(expected)", sourceLocation: sourceLocation)
}

func expectPoints(
    _ actual: Double,
    _ expected: Double,
    _ label: String,
    sourceLocation: SourceLocation = #_sourceLocation
) {
    #expect(abs(actual - expected) <= 0.001 + 1e-9, "\(label): got \(actual), expected \(expected)", sourceLocation: sourceLocation)
}
