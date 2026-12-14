import Foundation
import Testing
@testable import WorthCore

@Suite("Rounding and conversions")
struct MoneyTests {
    @Test("Half-up rounds ties away from zero")
    func halfUp() {
        #expect(dec("133.215").roundedToCents == dec("133.22"))
        #expect(dec("33.705").roundedToCents == dec("33.71"))
        #expect(dec("9.32505").roundedToCents == dec("9.33"))
        #expect(dec("0.125").roundedToCents == dec("0.13"))
        #expect(dec("0.124999").roundedToCents == dec("0.12"))
        #expect(dec("-2.5").roundedToDollars == -3)
        #expect(dec("93438.5").roundedToDollars == 93439)
        #expect(dec("0.05").roundedHalfUp(scale: 1) == dec("0.1"))
    }

    @Test("Whole numbers and percentages")
    func wholeNumbers() {
        #expect(dec("0.3289").wholePercent == 33)
        #expect(dec("0.005").wholePercent == 1)
        #expect(dec("1.5852").wholePercent == 159)
        #expect(dec("940.5").roundedInt == 941)
        #expect(Decimal.nan.roundedInt == 0)
    }

    @Test("Double conversions")
    func conversions() {
        #expect(dec("266.43").asDouble == 266.43)
        #expect(Decimal.fromDouble(389.991234567) == dec("389.991235"))
        #expect(Decimal.fromDouble(-0.000_000_1) == 0)
        #expect(!Decimal.fromDouble(-0.000_000_1).isNaN)
        #expect(Decimal.fromDouble(.infinity).isNaN)
        #expect(Decimal.fromDouble(1e15) == dec("1000000000000000"))
    }

    @Test("Work durations read as X hr Y min")
    func workDuration() {
        let t1 = WorkDuration(hours: dec("266.43") / 17)
        #expect(t1.totalMinutes == 940)
        #expect(t1.hours == 15 && t1.minutes == 40)
        #expect(!t1.isUnderAnHour)
        #expect(WorkDuration(totalMinutes: 59).isUnderAnHour)
        #expect(WorkDuration(totalMinutes: 60).hours == 1)
        #expect(WorkDuration(totalMinutes: 60).minutes == 0)
    }
}

@Suite("Keypad")
struct AmountEntryTests {
    @Test("Starts at $0")
    func startsAtZero() {
        let entry = AmountEntry()
        #expect(entry.text == "0")
        #expect(entry.amount == 0)
        #expect(entry.isZero)
    }

    @Test("Typing digits replaces the leading zero")
    func digits() {
        var entry = AmountEntry()
        let zeroOnZero = entry.press(.digit(0))
        let two = entry.press(.digit(2))
        #expect(!zeroOnZero)
        #expect(two)
        entry.press(.digit(4))
        entry.press(.digit(9))
        #expect(entry.text == "249")
        #expect(entry.amount == 249)
        let notADigit = entry.press(.digit(10))
        #expect(!notADigit)
    }

    @Test("At most two decimals and one decimal point")
    func decimals() {
        var entry = AmountEntry()
        let firstPoint = entry.press(.decimalPoint)
        #expect(firstPoint)
        #expect(entry.text == "0.")
        #expect(entry.amount == 0)
        let secondPoint = entry.press(.decimalPoint)
        #expect(!secondPoint)
        entry.press(.digit(5))
        entry.press(.digit(5))
        let thirdDecimal = entry.press(.digit(5))
        #expect(!thirdDecimal)
        #expect(entry.amount == dec("0.55"))
    }

    @Test("Tops out at $9,999,999.99")
    func maximum() {
        var entry = AmountEntry()
        for _ in 0..<7 { entry.press(.digit(9)) }
        let eighthWholeDigit = entry.press(.digit(9))
        #expect(!eighthWholeDigit)
        entry.press(.decimalPoint)
        entry.press(.digit(9))
        entry.press(.digit(9))
        #expect(entry.amount == AmountEntry.maximum)
        #expect(AmountEntry.maximum == dec("9999999.99"))
        let pastMaximum = entry.press(.digit(9))
        #expect(!pastMaximum)
        #expect(entry.displayText() == "9,999,999.99")
    }

    @Test("Delete steps back to $0; clear resets")
    func deleteAndClear() {
        var entry = AmountEntry()
        for key: AmountEntry.Key in [.digit(1), .digit(2), .decimalPoint, .digit(5)] { entry.press(key) }
        entry.press(.delete)
        #expect(entry.text == "12.")
        entry.press(.delete)
        entry.press(.delete)
        #expect(entry.text == "1")
        entry.press(.delete)
        #expect(entry.text == "0")
        let deleteOnZero = entry.press(.delete)
        #expect(!deleteOnZero)
        entry.press(.digit(7))
        entry.clear()
        #expect(entry.text == "0")
    }

    @Test("Display groups the whole part and keeps the typed fraction")
    func display() {
        #expect(AmountEntry(amount: dec("1234567.5")).displayText() == "1,234,567.5")
        #expect(AmountEntry(amount: 1000).displayText() == "1,000")
        #expect(AmountEntry(amount: 999).displayText() == "999")
        var typed = AmountEntry()
        typed.press(.digit(1))
        typed.press(.digit(2))
        typed.press(.decimalPoint)
        #expect(typed.displayText() == "12.")
        typed.press(.digit(5))
        typed.press(.digit(0))
        #expect(typed.displayText(groupingSeparator: ".", decimalSeparator: ",") == "12,50")
    }

    @Test("Starting amounts are clamped and rounded")
    func startingAmounts() {
        #expect(AmountEntry(amount: dec("6.5")).text == "6.5")
        #expect(AmountEntry(amount: 249).text == "249")
        #expect(AmountEntry(amount: 20_000_000).amount == AmountEntry.maximum)
        #expect(AmountEntry(amount: -5).text == "0")
        #expect(AmountEntry(amount: dec("1.005")).text == "1.01")
    }
}
