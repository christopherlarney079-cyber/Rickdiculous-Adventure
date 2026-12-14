import Foundation

/// The Check keypad's state, in the style of Apple Cash: starts at "0", allows at most two
/// decimals, and tops out at $9,999,999.99.
public struct AmountEntry: Sendable, Hashable {
    public enum Key: Sendable, Hashable {
        case digit(Int)
        case decimalPoint
        case delete
    }

    public static let maxWholeDigits = 7
    public static let maxFractionDigits = 2
    /// The largest amount the keypad accepts.
    public static let maximum = Decimal(999_999_999) / 100

    /// Exactly what was typed: "0", "12", "12.", "12.5".
    public private(set) var text: String

    public init() {
        text = "0"
    }

    /// Starts from an amount, for editing or demo data. Clamped to 0...maximum, rounded to cents.
    public init(amount: Decimal) {
        let clamped = min(max(amount, 0), Self.maximum).roundedToCents
        text = clamped.description
    }

    public var amount: Decimal {
        let digits = text.hasSuffix(".") ? String(text.dropLast()) : text
        return Decimal(string: digits) ?? 0
    }

    public var isZero: Bool { amount == 0 }

    /// Applies a key and returns whether it was accepted, so the UI can react to a rejected key.
    @discardableResult
    public mutating func press(_ key: Key) -> Bool {
        switch key {
        case .digit(let digit):
            guard (0...9).contains(digit) else { return false }
            if let point = text.firstIndex(of: ".") {
                guard text[text.index(after: point)...].count < Self.maxFractionDigits else { return false }
                text.append(String(digit))
            } else if text == "0" {
                guard digit != 0 else { return false }
                text = String(digit)
            } else {
                guard text.count < Self.maxWholeDigits else { return false }
                text.append(String(digit))
            }
            return true
        case .decimalPoint:
            guard !text.contains(".") else { return false }
            text.append(".")
            return true
        case .delete:
            guard text != "0" else { return false }
            text.removeLast()
            if text.isEmpty { text = "0" }
            return true
        }
    }

    /// Long-press on delete.
    public mutating func clear() {
        text = "0"
    }

    /// The typed amount with the whole part grouped: "1,234.5". The fraction stays exactly as
    /// typed, so "12." and "12.50" show the way they were entered.
    public func displayText(groupingSeparator: String = ",", decimalSeparator: String = ".") -> String {
        let parts = text.split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false)
        let whole = Array(parts[0])
        var grouped = ""
        for (index, character) in whole.enumerated() {
            if index > 0 && (whole.count - index) % 3 == 0 {
                grouped += groupingSeparator
            }
            grouped.append(character)
        }
        guard parts.count > 1 else { return grouped }
        return grouped + decimalSeparator + parts[1]
    }
}
