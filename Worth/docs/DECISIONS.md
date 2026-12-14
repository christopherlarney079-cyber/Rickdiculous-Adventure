# Decisions

Non-obvious choices, newest last. Each entry says what was decided and why.

## Project and toolchain

**1. Worth lives in `Worth/` on branch `claude/focused-pasteur-qb5hzv` of the `rickdiculous-adventure` repository.**
The first session ran in a cloud container whose only repository was this one, and the container is deleted when the session ends. Commits on this branch stand in for `git init`. To move Worth into its own repository with its history:
`git subtree split --prefix=Worth -b worth-main`, then push `worth-main` to a new repository.

**2. Milestone 1 was built and tested on Linux with Swift 6.0.3, because Xcode wasn't available.**
The toolchain came from Ubuntu's `swiftlang` package. The manifest uses `swift-tools-version: 6.0` (Swift 6 language mode, strict concurrency) so the same package builds with Swift 6.0.3 on Linux and with Xcode 26's Swift. The iOS platform is written `.iOS("26.0")` because `.v26` needs tools version 6.2.

## Math

**3. `Lifespan` is a number of months, not a fixed list.**
Acceptance test T5 says "Lasts 4 yrs", which the Check sheet doesn't offer. The engine accepts any length. The UI offers `Lifespan.options`: 1 month, 6 months, and 1, 2, 3, 5, and 10 years.

**4. "Half-up" means ties round away from zero (`NSDecimalRound` with `.plain`).**
This matches Python's `ROUND_HALF_UP` and Java's `HALF_UP`. It only differs from rounding toward +∞ for negative values, such as spending money below zero.

**5. Converting between `Double` and `Decimal`.**
`Decimal` → `Double` parses the exact decimal digits, which gives the correctly rounded `Double` on every platform. `Double` → `Decimal` keeps six decimal places. A product of money and an exponent factor (for example, interest avoided) is computed in `Double` and converted once. Converting the factor first would lose cents on large amounts.

**6. Budget share is divided in `Decimal`.**
This makes boundary cases compare exactly as written. A share of exactly 0.10, 0.50, or 1.0 doesn't trip "> 0.10", "> 0.50", or "> 1.0".

**7. Floating-point noise is removed before rounding the score and comparing parts.**
The score and each part's fraction are rounded to 9 decimal places first. A sum that is exactly 69.5 then shows 70, and parts that tie exactly are treated as tied (A, B, C, D, E order). The effect is far below anything displayed.

**8. When there's no pay, the time cost is `nil`.**
Part B scores 0 because the minutes per use are infinite, and the rest of the verdict still computes.

**9. Emergency-fund and 401(k) figures for a repeating purchase use one purchase, not a year.**
This follows T3 ($0.22 of interest on $6.42). The "Automate it" line covers the recurring amount: the monthly cost invested for 30 years, in today's dollars.

**10. Age skipped, or retirement age at or below age.**
Horizons are 10 and 30 years only. The invest step then quotes the 30-year value, marked as not at retirement.

**11. "Grown since you skipped it" counts fractional days (elapsed seconds ÷ 86,400) and uses today's dollars.**
Today's dollars is the default view everywhere else in the app.

**12. What skipping saves.**
It's the one-time total, or one year of a repeating purchase, matching the "Save $1,669.20 a year" button (`PriceBreakdown.savedBySkipping`).

**13. Default sales tax is 0%.**
Rates differ by place, so Worth doesn't guess. The Check sheet's tax toggle stays off until a rate is set in You.

## Verdict copy

**14. Reason sentences are a structured enum in WorthCore (`ReasonSentence`).**
Numbers in each case are already rounded for display. The app maps each case to a String Catalog sentence, and the engine tests pin both the choice of sentence and its number.

**15. Strength or weakness wording.**
A Worth it verdict explains its strongest part with the positive sentence. Other verdicts explain their weakest part with the cautionary one.

**16. Sentences the spec didn't spell out.**
- C, Not sure: "You're not sure you need it."
- D, A few days: "You've wanted it for a few days. Give it a little longer."
- E with high-interest debt: "You're carrying 24% APR debt."
- E with unknown savings: "Add your emergency savings in You to check your safety net."
- E as a strength under 3 months: "You have 2.4 months of essentials saved."
- A when spending money ≤ 0 (only reachable for a need): "Your essentials already use all of your take-home pay."

## Check keypad

**17. Keypad rules live in WorthCore (`AmountEntry`) so they're unit-tested.**
At most 7 whole digits and 2 decimals is exactly the $9,999,999.99 cap. It rejects a leading zero, a second decimal point, a third decimal, and an eighth whole digit. Each rejected key returns `false`, so the UI can respond.

## Tests

**18. Display values are checked exactly, on top of the spec's tolerances.**
Non-projection money (totals, cost per use, interest, match) must also equal the spec's value after display rounding. This is stricter than ±$0.01 and catches half-up mistakes such as $33.705 → $33.71. Projections use the spec's ±$0.01 tolerance.
