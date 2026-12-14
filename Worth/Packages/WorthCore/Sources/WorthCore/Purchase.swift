import Foundation

/// "Need it or want it?"
public enum Necessity: String, Codable, Sendable, CaseIterable, Hashable {
    case need
    case notSure
    case want
}

/// "How long have you wanted it?"
public enum WantedFor: String, Codable, Sendable, CaseIterable, Hashable {
    case justNow
    case aFewDays
    case weeksOrMore
}

/// "How often will you use it?" (one-time purchases)
public enum UsageFrequency: String, Codable, Sendable, CaseIterable, Hashable {
    case daily
    case fewTimesAWeek
    case weekly
    case monthly
    case fewTimesAYear
    case justOnce

    /// 365 / 156 / 52 / 12 / 4. `nil` for Just once.
    public var usesPerYear: Int? {
        switch self {
        case .daily: 365
        case .fewTimesAWeek: 156
        case .weekly: 52
        case .monthly: 12
        case .fewTimesAYear: 4
        case .justOnce: nil
        }
    }
}

/// "How long will it last?" (one-time purchases, hidden for Just once), in whole months.
/// The Check sheet offers `options`; the engine accepts any length (acceptance test T5 uses 4 years).
public struct Lifespan: Codable, Sendable, Hashable, Comparable {
    public let months: Int

    public init(months: Int) {
        self.months = months
    }

    public static func years(_ years: Int) -> Lifespan { Lifespan(months: years * 12) }

    public static let oneMonth = Lifespan(months: 1)
    public static let sixMonths = Lifespan(months: 6)
    public static let oneYear = Lifespan.years(1)
    public static let twoYears = Lifespan.years(2)
    public static let threeYears = Lifespan.years(3)
    public static let fiveYears = Lifespan.years(5)
    public static let tenYears = Lifespan.years(10)

    /// The Check sheet's choices, in order. Two years is preselected.
    public static let options: [Lifespan] = [.oneMonth, .sixMonths, .oneYear, .twoYears, .threeYears, .fiveYears, .tenYears]

    /// 1 month = 1/12, 6 months = 0.5.
    public var years: Decimal { Decimal(months) / 12 }

    public static func < (lhs: Lifespan, rhs: Lifespan) -> Bool { lhs.months < rhs.months }
}

/// How often a repeating purchase happens.
public enum Cadence: String, Codable, Sendable, CaseIterable, Hashable {
    case everyDay
    case workdays
    case weekly
    case monthly
    case yearly

    /// 365 / 260 / 52 / 12 / 1.
    public var purchasesPerYear: Int {
        switch self {
        case .everyDay: 365
        case .workdays: 260
        case .weekly: 52
        case .monthly: 12
        case .yearly: 1
        }
    }
}

/// "One-time or repeats?"
public enum PurchaseKind: Codable, Sendable, Hashable {
    case oneTime(usage: UsageFrequency, lifespan: Lifespan)
    case repeats(Cadence)

    /// One-time, used weekly, lasting 2 years: the Check sheet's preselected answers.
    public static let `default` = PurchaseKind.oneTime(usage: .weekly, lifespan: .twoYears)

    public var isRepeating: Bool {
        if case .repeats = self { return true }
        return false
    }
}

/// One purchase being checked.
public struct Purchase: Codable, Sendable, Hashable {
    /// The sticker price, before sales tax.
    public var price: Decimal
    public var necessity: Necessity
    public var kind: PurchaseKind
    public var wantedFor: WantedFor
    /// The Check sheet's "Add sales tax" toggle.
    public var addsSalesTax: Bool

    public init(
        price: Decimal,
        necessity: Necessity = .want,
        kind: PurchaseKind = .default,
        wantedFor: WantedFor = .aFewDays,
        addsSalesTax: Bool = true
    ) {
        self.price = price
        self.necessity = necessity
        self.kind = kind
        self.wantedFor = wantedFor
        self.addsSalesTax = addsSalesTax
    }
}
