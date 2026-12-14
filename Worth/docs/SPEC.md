# Worth: build brief for Claude Code

You're building **Worth**, a native iPhone app that answers one question before someone spends money: **"Is it worth it, or worth more later?"** The user types a price, taps through up to three one-tap questions, and gets:

1. A clear verdict (**Worth it**, **Think it over**, or **Skip it**) with a 0–100 score and one plain-English reason.
2. The price in **hours of their own work**.
3. What the money could **grow to if invested** instead.
4. The **single best place to put that money instead**, with simple how-to steps.

The bar: it should look and feel like Apple designed it as a first-party iOS app, and every number must be exactly right.

**Ownership.** This is a new project and the code is yours. Refactor, rename, and delete freely instead of adding new code beside old code. Make sensible, Apple-like decisions without asking me, and log each non-obvious one in `docs/DECISIONS.md`. Stop and ask only when you're truly blocked (for example, Xcode isn't installed).

---

## 1. Platform and stack (non-negotiable)

- Native **SwiftUI**, **iPhone only**, portrait. Swift 6 language mode, strict concurrency, zero warnings.
- Deployment target **iOS 26.0**; build with the newest Xcode and SDK on this Mac. Get Liquid Glass from system components and APIs (`TabView` with `Tab`, toolbars, sheets, `.glassEffect`, `GlassEffectContainer`, `.buttonStyle(.glass)` and `.buttonStyle(.glassProminent)`). Wrap anything newer than iOS 26 in `#available`.
- `@Observable` for state, **SwiftData** for storage, **Swift Charts** for charts, **Swift Testing** (`@Test`, `#expect`) for unit tests, XCUITest for a few core UI flows.
- **No third-party dependencies. No network calls.** No accounts, analytics, ads, or tracking. Add a `PrivacyInfo.xcprivacy` manifest.
- Layout:
  - `Packages/WorthCore/`: a local Swift package holding ALL math, verdict, and recommendation logic. No SwiftUI imports. Tested with `swift test`.
  - `App/`: the SwiftUI app, organized by feature: `Onboarding`, `Check`, `Result`, `Saved`, `You`, `DesignSystem`.
  - `project.yml`: generate the Xcode project with **XcodeGen** so everything builds from the terminal. If `xcodegen` is missing, install it with Homebrew; if Homebrew is missing, ask me.
  - `docs/`: `SPEC.md`, `PLAN.md`, `DECISIONS.md`, `screenshots/`.
- `git init` and commit after each milestone.

---

## 2. Design: make it look like Apple built it

Target: an app that would sit naturally beside Wallet, Stocks, and Fitness. Follow Apple's Human Interface Guidelines and choose restraint over decoration.

**Principles**
- One primary action per screen. Primary buttons are full-width, about 54 pt tall, and in the bottom third where a thumb lands. Every tap target is at least 44×44 pt.
- Liquid Glass belongs to the floating control layer only (tab bar, toolbars, the bottom action bar, primary buttons). Content cards sit on standard grouped backgrounds. Never stack glass on glass.
- Use the system for everything: SF Pro text styles with Dynamic Type, SF Symbols, semantic colors, standard sheets, navigation, and `Form`.
- Numbers are the hero: SF Pro Rounded, `.monospacedDigit()`, animated with `.contentTransition(.numericText())`.

**Tokens** (define once in `DesignSystem/`, use everywhere)
- Color: accent is system green. Verdicts: Worth it `.green`, Think it over `.orange`, Skip it `.red`. Background `systemGroupedBackground`; cards `secondarySystemGroupedBackground`. Full Light and Dark support. No hard-coded hex colors.
- Shape and spacing: continuous-corner rounded rectangles (cards 22–26 pt radius), 16–20 pt screen margins, 8-pt spacing grid.
- Motion: springs around 0.35 s with low bounce; `.symbolEffect(.bounce)` when a verdict appears. Under Reduce Motion, use fades instead.
- Haptics with `.sensoryFeedback`: `.selection` on keypad keys and choices, `.success` when the user skips a purchase, `.warning` when a Skip it verdict appears.

**Don't** use Apple logos, Apple's app icons, emoji in the interface, decorative gradients or shadows, custom fonts, or web views. Don't put SF Symbols in the app icon (Apple's symbol license doesn't allow it). Never shame the user: the tone is calm, direct, and kind.

**App icon:** a clean placeholder you draw yourself (a simple white sprout or balance-scale shape on system green), 1024×1024, in the asset catalog. Add a README note on turning it into a layered icon in Icon Composer later.

---

## 3. Screens and flow

Tabs: **Check**, **Saved**, **You**.

**Onboarding** (first launch only; four short pages; one question per page; large title; "Continue" as the prominent button and "Skip" as secondary; page dots; everything editable later in You)
1. **Pay:** Hourly or Salary (segmented), amount, hours per week (default 40), share of pay taken by taxes (default 20%).
2. **Essentials:** monthly cost of rent, bills, groceries, and minimum debt payments. If skipped, use 60% of take-home pay.
3. **Safety net:** emergency savings in dollars (skipped = unknown), and any high-interest debt: balance and APR (skipped = none).
4. **Age:** age and retirement age (default 65). Optional toggle "My job offers a 401(k) match I'm not fully getting" with a match rate of 50% or 100%.

Finish on a "You're set" summary showing take-home pay per hour and monthly spending money.

**Check** (the core flow; two taps minimum: price, then Check)
- Amount entry in the style of Apple Cash: a huge centered amount starting at "$0" and a custom 3×4 keypad (1–9, ".", 0, delete; long-press delete clears; at most 2 decimals; max $9,999,999.99). The amount shrinks to fit (`minimumScaleFactor`). Optional "What is it?" text field.
- "Next" opens a sheet with up to three one-tap questions. Defaults are preselected, so the user can tap **Check** right away:
  1. **Need it or want it?** Need / Not sure / Want (default Want)
  2. **One-time or repeats?** One-time (default), or Repeats, which reveals Every day / Workdays / Weekly / Monthly / Yearly.
     - One-time also shows **How often will you use it?** Daily / A few times a week / Weekly (default) / Monthly / A few times a year / Just once, and **How long will it last?** 1 month / 6 months / 1 / 2 (default) / 3 / 5 / 10 years (hidden for Just once).
  3. **How long have you wanted it?** Just now / A few days (default) / Weeks or more
  - A small "Add sales tax (X%)" toggle, on by default when the profile's sales tax is above 0.
- **Check** transitions the same sheet to the Result at the large detent.

**Result**
1. **Verdict:** SF Symbol (`checkmark.circle.fill`, `hourglass`, or `xmark.circle.fill`) in the verdict color, the verdict as a large title, a score ring ("64 / 100"), and ONE reason sentence (section 5).
2. **Your time:** "15 hr 40 min of work" and "2.6 workdays". For repeating purchases: "… of work a year".
3. **If you invested it:** a Swift Charts area chart from today to retirement; headline value at retirement; rows for 10 years, 30 years, and "At 65"; a Today's dollars (default) / Future dollars toggle; footnote "7% return · 3% inflation · Estimates, not guarantees."
4. **Value** (one-time only): "$0.24 per use".
5. **Do this instead:** the single best next move from section 6, with a title, the dollar figure, three numbered steps, and a "Why this first?" disclosure.
6. **Bottom glass action bar:** **Skip it · Save $266.43** (prominent, green; repeats show "Save $1,669.20 a year"), **Wait 72 hours** (the suggested wait from section 5), and **Buy anyway** (plain). Skip plays the success haptic and animates the saved total. Wait schedules a local notification and adds the item to Waiting. Buy anyway logs it in a neutral tone.

**Saved:** large title. A header card shows the amount skipped this month and all-time, "= X hr of work kept", and "Could be $Y at 65 (today's dollars)". Sections: Waiting (live countdowns with `Text(timerInterval:)`), Skipped, Bought. Swipe to delete. Empty states use `ContentUnavailableView`.

**You:** a native `Form` with Pay, Monthly money, Safety net, Debt, Retirement accounts, Assumptions (return preset Cautious 5% / Moderate 7% (default) / Historical U.S. stocks 10%; inflation 3%; sales tax %; savings APY 3.5% with the hint "Edit to match your bank"), **How Worth calculates** (a plain-English page explaining every formula in sections 4–6), and Reset all data.

**Notifications:** ask for permission the first time the user taps Wait, not before. When a wait ends: "Still want the {item}?" with the actions **Skip it** and **Still want it**.

**Accessibility (required):** Dynamic Type through AX5 with no clipped numbers (use `ViewThatFits` or switch stack axes), VoiceOver labels everywhere ("Fifteen hours forty minutes of work"), an accessibility summary for the chart, Reduce Motion, Reduce Transparency, Increase Contrast, Light and Dark. Check the smallest and largest current iPhone simulators. Put all text in a String Catalog (English only for now).

---

## 4. The math: implement exactly

All of it lives in `WorthCore`. Keep money as `Decimal`; do exponent math in `Double`; round only for display unless a rule says otherwise. Display rounding is half-up. Projections (anything from the growth formulas) display in whole dollars; everything else displays in cents. Percentages display as whole numbers.

**Pay and budget**
- grossHourly = hourly rate, or salary ÷ (hoursPerWeek × 52)
- netHourly = grossHourly × (1 − taxRate)
- monthlyTakeHome = netHourly × hoursPerWeek × 52 ÷ 12
- spendingMoney = monthlyTakeHome − monthlyEssentials (may be ≤ 0)
- emergencyMonths = emergencySavings ÷ monthlyEssentials. If essentials = 0: 3 when savings > 0, else 0. If savings were skipped: unknown.
- hasHighInterestDebt = debt balance > 0 AND APR ≥ 8%

**Price**
- perPurchaseTotal = price × (1 + salesTax), rounded to cents half-up, like a store. With the tax toggle off, it's just the price.
- One-time: monthlyCost = perPurchaseTotal.
- Repeats: purchasesPerYear = 365 / 260 / 52 / 12 / 1 (Every day / Workdays / Weekly / Monthly / Yearly); annualCost = perPurchaseTotal × purchasesPerYear, rounded to cents; monthlyCost = annualCost ÷ 12.

**Time cost**
- workHours = perPurchaseTotal ÷ netHourly (Repeats: annualCost ÷ netHourly, per year).
- Show workHours × 60, rounded to the nearest minute, as "X hr Y min" ("Y min" under an hour). workdays = workHours ÷ (hoursPerWeek ÷ 5), one decimal.

**Cost per use**
- usesPerYear = 365 / 156 / 52 / 12 / 4 (Daily / A few times a week / Weekly / Monthly / A few times a year).
- totalUses = 1 for Just once; otherwise max(1, usesPerYear × lifespanYears), where 1 month = 1/12 and 6 months = 0.5.
- costPerUse = perPurchaseTotal ÷ totalUses. Repeats: costPerUse = perPurchaseTotal.

**Growth if invested** (compute in today's dollars, then convert)
- realRate = (1 + expectedReturn) ÷ (1 + inflation) − 1
- One-time, invested now: today(n) = perPurchaseTotal × (1 + realRate)^n
- Repeats, deposited at the end of each month and constant in today's dollars: i = (1 + realRate)^(1/12) − 1; today(n) = monthlyCost × ((1 + realRate)^n − 1) ÷ i. If realRate = 0: monthlyCost × 12n.
- future(n) = today(n) × (1 + inflation)^n
- Amount put in. One-time: perPurchaseTotal in both views. Repeats: today's view = annualCost × n; future view = monthlyCost × g × (g^(12n) − 1) ÷ (g − 1), where g = (1 + inflation)^(1/12) (if inflation = 0: monthlyCost × 12n).
- Growth = value − amount put in, in the same view.
- Horizons: 10 years, 30 years, and retirementAge − age when that's above 0. The chart plots yearly points from 0 to the longest horizon.
- Saved tab, "grown since you skipped it": the one-time formula with n = daysSinceSkip ÷ 365.25.

---

## 5. Verdict engine: implement exactly

score = A + B + C + D + E (max 100). Helper `scale(x, best, worst, points)`: full points when x ≤ best, 0 when x ≥ worst, linear in between.

| Part | Max | Rule |
|---|---|---|
| A · Fits your budget | 30 | share = monthlyCost ÷ spendingMoney; A = scale(share, 0.05, 0.50, 30). If spendingMoney ≤ 0: A = 0 and share = ∞. |
| B · Value per use | 20 | minutesPerUse = costPerUse ÷ netHourly × 60; B = scale(minutesPerUse, 10, 480, 20) |
| C · Need vs want | 20 | Need 20 · Not sure 12 · Want 8 |
| D · Impulse check | 10 | Just now 0 · A few days 5 · Weeks or more 10 |
| E · Safety net | 20 | E1 = 10 × min(emergencyMonths ÷ 3, 1), or 5 if unknown; E2 = 0 if hasHighInterestDebt, else 10 |

- displayScore = score rounded half-up. Base verdict from displayScore: 70 and up is Worth it; 45–69 is Think it over; under 45 is Skip it.
- Gates, applied in this order after the base verdict ("non-need" means Want or Not sure):
  - **G1 Over budget:** non-need AND share > 1.0 → Skip it, and don't apply G2–G4.
  - **G2 Debt first:** non-need AND hasHighInterestDebt → cap at Think it over.
  - **G3 Thin cushion:** non-need AND emergencyMonths known AND < 1 AND share > 0.10 → cap at Think it over.
  - **G4 Need floor:** Need → never below Think it over.
  - G1 is recorded whenever its condition holds. G2–G4 are recorded only when they change the verdict.
- **Reason sentence.** If a gate is recorded, use that gate's sentence. Otherwise, for Worth it use the part with the highest fraction of its max; for the other verdicts use the part with the lowest fraction (ties go in the order A, B, C, D, E). Include the real number when there is one. Examples:
  - G1: "It costs more than a month of your spending money ($810)." When spendingMoney ≤ 0: "Your essentials already use all of your take-home pay."
  - G2: "Pay down your 24% APR debt first." G3: "Your emergency fund covers 0.5 months. Build it to 3 first." G4: "You need it. Compare prices, buy refurbished, or get a second quote."
  - A: "It's 33% of your monthly spending money." / "It fits easily: 4% of your monthly spending money."
  - B: "That's about 2 hr 10 min of work per use." / "About $0.24 per use. Great value."
  - C: "It's a want, not a need." / "You need it."
  - D: "You just saw it. Give it a few days." / "You've wanted it for weeks. Not an impulse."
  - E: "Your emergency fund covers 1.5 months; aim for 3." / "Your safety net is solid."
- **Suggested wait:** share < 0.10 → 24 hours; share ≤ 0.50 → 72 hours; above 0.50 → 30 days.

---

## 6. "Do this instead": the invest-it-instead engine

Show the FIRST step that applies (a standard financial order of operations), with its dollar figure and three short how-to steps:

1. **High-interest debt** (hasHighInterestDebt): "Put it toward your 24% APR debt." Figure: interest avoided over a year = perPurchaseTotal × ((1 + APR ÷ 12)^12 − 1). Describe it as a guaranteed return.
2. **Emergency fund under 3 months, or unknown:** "Add it to your emergency fund in a high-yield savings account." Figure: one year of interest = perPurchaseTotal × APY. When savings are known, also show the new cushion: (emergencySavings + perPurchaseTotal) ÷ monthlyEssentials, in months with one decimal.
3. **Unclaimed 401(k) match** (toggle on): "Raise your 401(k) contribution to get the full match." Figure: instant match = perPurchaseTotal × matchRate.
4. **Otherwise, invest it:** "Put it in a Roth IRA and buy a low-cost total-market index fund or target-date fund." Figure: the today's-dollars value at retirement (section 4). Steps: open a Roth IRA at a low-cost brokerage (for example Fidelity, Schwab, or Vanguard); move the money in; buy one broad index fund or target-date fund and turn on automatic monthly investing. Note that a Roth IRA needs earned income and that income and contribution limits apply. If you show the current IRA contribution limit, verify it on irs.gov first and keep it in one constant with the year and the source URL; if you can't verify it, leave the number out.

- For repeating purchases, add an "Automate it" line, for example: "$139.10 a month → $93,439 in 30 years (today's dollars)."
- Footer on every result: "Estimates for education, not financial advice. Investments can lose value." Never name individual stocks, tickers, or crypto.

---

## 7. Acceptance tests: must pass exactly

Put all of these in `WorthCoreTests`. Tolerance: ±$0.01 for dollar values and ±0.001 for part scores. displayScore, verdict, gate, and reason part must match exactly. "Reason part" names which sentence section 5 shows (a part letter or a gate). Then add your own edge cases: $0, $9,999,999.99, 0% return, 0% inflation, spending money ≤ 0, the salary path, a 1-month lifespan, Just once, and Not sure.

Every profile: expected return 7%, inflation 3%, age 25, retirement age 65 (so horizons are 10, 30, and 40 years), savings APY 3.5%, no 401(k) match unless stated.
- **A:** hourly $20, 30 hr/week, taxes 15%, essentials $1,400, emergency savings $2,100, no debt, sales tax 7% → netHourly $17.00 · take-home $2,210.00 · spending money $810.00 · emergencyMonths 1.5 · realRate 0.0388349515
- **B:** A, but emergency savings $4,200 and debt of $3,000 at 24% APR
- **C:** A, but emergency savings $700
- **D:** A, but emergency savings $4,200
- **M:** D, plus an unclaimed 401(k) match at 50%
- **S:** salary $62,400, 40 hr/week, taxes 20%, essentials $2,500, emergency savings skipped, no debt, sales tax 0% → netHourly $24.00 · take-home $4,160.00 · spending money $1,660.00
- **Z:** A, but essentials $2,300 → spending money −$90.00

**T1** — Profile A · $249 · Want · Used: Daily · Lasts 3 yrs · Wanted: Weeks or more
- Total $266.43 · work 940 min ("15 hr 40 min") · 2.6 workdays · 1,095 uses · $0.24/use · share 0.3289
- Parts: A 11.405 · B 20.000 · C 8 · D 10 · E1 5.000 · E2 10 = 64.405 → **64 → Think it over** (no gate) · reason part: A · suggested wait: 72 hours
- Invested, today's $: 10y $389.99 · 30y $835.56 · 40y $1,223.05
- Invested, future $: 10y $524.11 · 30y $2,028.13 · 40y $3,989.64
- Do instead: emergency fund · 1-yr interest $9.33 · cushion → 1.7 months

**T2** — Profile A · $1,200 · Want · Used: Weekly · Lasts 5 yrs · Wanted: Just now
- Total $1,284.00 · work 4,532 min ("75 hr 32 min") · 12.6 workdays · 260 uses · $4.94/use · share 1.5852
- Parts: A 0.000 · B 19.684 · C 8 · D 0 · E1 5.000 · E2 10 = 42.684 → **43 → Skip it** (G1) — base Skip it · reason part: G1 · suggested wait: 30 days
- Invested, today's $: 10y $1,879.45 · 30y $4,026.81 · 40y $5,894.23
- Invested, future $: 10y $2,525.82 · 30y $9,774.14 · 40y $19,227.20
- Do instead: emergency fund · 1-yr interest $44.94 · cushion → 2.4 months

**T3** — Profile A · $6 · Want · Repeats: Workdays · Wanted: A few days
- Per purchase $6.42 · annual $1,669.20 · monthly $139.10 · work 5,891 min/yr ("98 hr 11 min" a year) · 16.4 workdays/yr · share 0.1717
- Parts: A 21.885 · B 19.461 · C 8 · D 5 · E1 5.000 · E2 10 = 69.346 → **69 → Think it over** (no gate) · reason part: C · suggested wait: 72 hours
- Invested, today's $: 10y $20,285.00 · 30y $93,438.73 · 40y $157,055.51
- Invested, future $: 10y $27,261.35 · 30y $226,800.32 · 40y $512,321.01
- Amount put in, today's $: 10y $16,692.00 · 30y $50,076.00 · 40y $66,768.00; future $: 10y $19,445.06 · 30y $80,697.52 · 40y $127,895.77
- Do instead: emergency fund · 1-yr interest $0.22 · cushion → 1.5 months

**T4** — Profile B · $100 · Want · Used: Daily · Lasts 2 yrs · Wanted: Weeks or more
- Total $107.00 · work 378 min ("6 hr 18 min") · 1.0 workdays · 730 uses · $0.15/use · share 0.1321
- Parts: A 24.527 · B 20.000 · C 8 · D 10 · E1 10.000 · E2 0 = 72.527 → **73 → Think it over** (G2) — base Worth it · reason part: G2 · suggested wait: 72 hours
- Invested, today's $: 10y $156.62 · 30y $335.57 · 40y $491.19
- Invested, future $: 10y $210.49 · 30y $814.51 · 40y $1,602.27
- Do instead: pay debt · interest avoided in 1 yr $28.70

**T5** — Profile A · $900 · Need · Used: Daily · Lasts 4 yrs · Wanted: A few days
- Total $963.00 · work 3,399 min ("56 hr 39 min") · 9.4 workdays · 1,460 uses · $0.66/use · share 1.1889
- Parts: A 0.000 · B 20.000 · C 20 · D 5 · E1 5.000 · E2 10 = 60.000 → **60 → Think it over** (no gate) · reason part: A · suggested wait: 30 days
- Invested, today's $: 10y $1,409.59 · 30y $3,020.11 · 40y $4,420.67
- Invested, future $: 10y $1,894.37 · 30y $7,330.60 · 40y $14,420.40
- Do instead: emergency fund · 1-yr interest $33.71 · cushion → 2.2 months

**T6** — Profile A · $1,500 · Need · Used: Just once · Wanted: Just now
- Total $1,605.00 · work 5,665 min ("94 hr 25 min") · 15.7 workdays · 1 use · $1,605.00/use · share 1.9815
- Parts: A 0.000 · B 0.000 · C 20 · D 0 · E1 5.000 · E2 10 = 35.000 → **35 → Think it over** (G4) — base Skip it · reason part: G4 · suggested wait: 30 days
- Invested, today's $: 10y $2,349.31 · 30y $5,033.52 · 40y $7,367.79
- Invested, future $: 10y $3,157.28 · 30y $12,217.67 · 40y $24,034.00
- Do instead: emergency fund · 1-yr interest $56.18 · cushion → 2.6 months

**T7** — Profile S · $500 · Want · Used: Weekly · Lasts 2 yrs · Wanted: A few days
- Total $500.00 · work 1,250 min ("20 hr 50 min") · 2.6 workdays · 104 uses · $4.81/use · share 0.3012
- Parts: A 13.253 · B 19.914 · C 8 · D 5 · E1 5.000 · E2 10 = 61.167 → **61 → Think it over** (no gate) · reason part: C · suggested wait: 72 hours
- Invested, today's $: 10y $731.87 · 30y $1,568.07 · 40y $2,295.26
- Invested, future $: 10y $983.58 · 30y $3,806.13 · 40y $7,487.23
- Do instead: emergency fund · 1-yr interest $17.50

**T8** — Profile S · $60 · Want · Used: Daily · Lasts 2 yrs · Wanted: Weeks or more
- Total $60.00 · work 150 min ("2 hr 30 min") · 0.3 workdays · 730 uses · $0.08/use · share 0.0361
- Parts: A 30.000 · B 20.000 · C 8 · D 10 · E1 5.000 · E2 10 = 83.000 → **83 → Worth it** (no gate) · reason part: A · suggested wait: 24 hours
- Invested, today's $: 10y $87.82 · 30y $188.17 · 40y $275.43
- Invested, future $: 10y $118.03 · 30y $456.74 · 40y $898.47
- Do instead: emergency fund · 1-yr interest $2.10

**T9** — Profile C · $90 · Want · Used: Daily · Lasts 2 yrs · Wanted: Weeks or more
- Total $96.30 · work 340 min ("5 hr 40 min") · 0.9 workdays · 730 uses · $0.13/use · share 0.1189
- Parts: A 25.407 · B 20.000 · C 8 · D 10 · E1 1.667 · E2 10 = 75.074 → **75 → Think it over** (G3) — base Worth it · reason part: G3 · suggested wait: 72 hours
- Invested, today's $: 10y $140.96 · 30y $302.01 · 40y $442.07
- Invested, future $: 10y $189.44 · 30y $733.06 · 40y $1,442.04
- Do instead: emergency fund · 1-yr interest $3.37 · cushion → 0.6 months

**T10** — Profile Z · $20 · Want · Used: Weekly · Lasts 1 yr · Wanted: Just now
- Total $21.40 · work 76 min ("1 hr 16 min") · 0.2 workdays · 52 uses · $0.41/use · spending money ≤ 0 → share ∞
- Parts: A 0.000 · B 20.000 · C 8 · D 0 · E1 3.043 · E2 10 = 41.043 → **41 → Skip it** (G1) — base Skip it · reason part: G1 · suggested wait: 30 days
- Invested, today's $: 10y $31.32 · 30y $67.11 · 40y $98.24
- Invested, future $: 10y $42.10 · 30y $162.90 · 40y $320.45
- Do instead: emergency fund · 1-yr interest $0.75 · cushion → 0.9 months

**T11** — Profile D · $249 · Want · Used: Daily · Lasts 3 yrs · Wanted: Weeks or more
- Total $266.43 · work 940 min ("15 hr 40 min") · 2.6 workdays · 1,095 uses · $0.24/use · share 0.3289
- Parts: A 11.405 · B 20.000 · C 8 · D 10 · E1 10.000 · E2 10 = 69.405 → **69 → Think it over** (no gate) · reason part: A · suggested wait: 72 hours
- Invested, today's $: 10y $389.99 · 30y $835.56 · 40y $1,223.05
- Invested, future $: 10y $524.11 · 30y $2,028.13 · 40y $3,989.64
- Do instead: invest (Roth IRA, index fund) · value at retirement (today's $) $1,223.05

**T12** — Profile M · $249 · Want · Used: Daily · Lasts 3 yrs · Wanted: Weeks or more
- Total $266.43 · work 940 min ("15 hr 40 min") · 2.6 workdays · 1,095 uses · $0.24/use · share 0.3289
- Parts: A 11.405 · B 20.000 · C 8 · D 10 · E1 10.000 · E2 10 = 69.405 → **69 → Think it over** (no gate) · reason part: A · suggested wait: 72 hours
- Invested, today's $: 10y $389.99 · 30y $835.56 · 40y $1,223.05
- Invested, future $: 10y $524.11 · 30y $2,028.13 · 40y $3,989.64
- Do instead: 401(k) match · instant match $133.22

---

## 8. How to work

1. Read this whole brief. Save it verbatim as `docs/SPEC.md`. Write `docs/PLAN.md` with the milestones below, then start. Don't wait for my approval.
2. Check the toolchain: `xcodebuild -version` and `xcrun simctl list devices available`. If Xcode is missing, stop and tell me.
3. **Milestone 1, engine:** build `WorthCore` and every test in section 7. Don't touch the UI until `swift test` is fully green. Never weaken a test to make it pass; fix the code.
4. **Milestone 2, skeleton:** the XcodeGen project, tabs, SwiftData models (`Profile`, and `Decision` storing the inputs, results, choice, and dates), and onboarding.
5. **Milestone 3, Check to Result:** the full flow, wired to `WorthCore`.
6. **Milestone 4:** Saved, Waiting, notifications, and You.
7. **Milestone 5, polish with your own eyes:** add a DEBUG-only launch argument (for example `-demoState resultThink`) that opens any screen with test data (use the T1, T2, and T8 inputs and profiles for the three verdicts). For every screen: build, install on a simulator, launch with the argument, and capture `xcrun simctl io booted screenshot` in light mode, in dark mode (`xcrun simctl ui booted appearance dark`), and at the largest accessibility text size (`xcrun simctl ui booted content_size accessibility-extra-extra-extra-large`). Look at each screenshot. Fix alignment, spacing, clipping, contrast, and anything that wouldn't pass an Apple design review. Repeat until clean, then save the final set in `docs/screenshots/`.
8. After each milestone: build, run all tests, and commit.

---

## 9. Definition of done

- `swift test` passes, including T1–T12; `xcodebuild test` passes on an iPhone simulator; there are zero warnings.
- Every screen has been reviewed in light mode, dark mode, and the largest text size, with screenshots saved.
- The "How Worth calculates" page matches the code exactly.
- `README.md` explains how to run the app in the simulator and on my iPhone with a free Apple ID, and what a paid Apple Developer account adds.
- Finish with a short summary: what you built, the test results, any decisions I should know about, and suggested Phase 2 ideas (a Home Screen widget, a Siri and Shortcuts "Is it worth it?" action, a Live Activity for waiting items, a shareable verdict card). Don't build Phase 2 until I ask.
