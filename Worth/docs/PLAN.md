# Worth: plan

Source of truth: `docs/SPEC.md` (the brief, verbatim). Non-obvious choices: `docs/DECISIONS.md`.

## Status

| Milestone | State |
|---|---|
| 0 · Spec saved, plan written | Done |
| Toolchain check | **Blocked for the app.** The first session ran in a Linux cloud container with no Xcode, and the only Mac folder shared over Remote Control wasn't available to cloud sessions. Milestone 1 doesn't need Xcode, so it was built and verified there with Swift 6.0.3. |
| 1 · Engine (`WorthCore` + every section 7 test) | Done. `swift test`: 52 test functions, 129 cases once the seven T1–T12 tests run for each case, all passing. Zero warnings with `-warnings-as-errors`. |
| 2 · Skeleton | Next. Needs a Mac with Xcode 26 or later. |
| 3 · Check → Result | Not started |
| 4 · Saved, Waiting, notifications, You | Not started |
| 5 · Polish with screenshots | Not started |

## How to pick this up on a Mac

1. `git clone` the repository, check out `claude/focused-pasteur-qb5hzv`, and `cd Worth`.
2. `xcodebuild -version` (Xcode 26 or later) and `xcrun simctl list devices available`.
3. `cd Packages/WorthCore && swift test` to confirm the engine is green on macOS too.
4. Continue at Milestone 2 below. Commit after each milestone.

## Milestone 1 · Engine: done

`Packages/WorthCore` holds all math, verdict, and recommendation logic with no UI imports.

| Spec section | Type | File |
|---|---|---|
| 4 · Pay and budget | `FinancialProfile`, `Budget` | `FinancialProfile.swift`, `Budget.swift` |
| 4 · Price, time cost, cost per use | `PriceBreakdown`, `TimeCost`, `WorkDuration`, `CostPerUse` | `PriceBreakdown.swift` |
| 4 · Growth if invested, grown since skip | `GrowthProjection`, `SkippedGrowth` | `GrowthProjection.swift` |
| 5 · Verdict engine | `VerdictResult`, `ScoreParts`, `Scoring`, `Gate`, `SuggestedWait` | `Verdict.swift` |
| 5 · Reason sentence | `ReasonSentence` | `ReasonSentence.swift` |
| 6 · Do this instead, Automate it | `Recommendation`, `AutomatePlan` | `Recommendation.swift` |
| Check keypad rules | `AmountEntry` | `AmountEntry.swift` |
| Everything for one result | `Evaluation` | `Evaluation.swift` |

Tests: `AcceptanceTests.swift` (T1–T12 and the profiles), `EdgeCaseTests.swift` (the brief's edge cases plus every rule boundary), `MoneyAndEntryTests.swift`.

## Milestone 2 · Skeleton

- `project.yml` (XcodeGen): iPhone-only app target `Worth`, iOS 26.0, portrait, Swift 6 mode, `SWIFT_STRICT_CONCURRENCY = complete`, `SWIFT_TREAT_WARNINGS_AS_ERRORS = YES`, local package `Packages/WorthCore`, unit-test target (Swift Testing) and UI-test target (XCUITest). Install `xcodegen` with Homebrew if missing.
- `App/` folders: `Onboarding`, `Check`, `Result`, `Saved`, `You`, `DesignSystem`.
- `PrivacyInfo.xcprivacy`: no tracking, no collected data. List `NSPrivacyAccessedAPICategoryUserDefaults` (reason `CA92.1`) only if `@AppStorage` or `UserDefaults` is used.
- `Localizable.xcstrings` String Catalog, English.
- App icon: a 1024×1024 white sprout on system green, drawn by script (no SF Symbols).
- SwiftData models:
  - `Profile`: maps to `WorthCore.FinancialProfile` plus `Assumptions` (return preset, inflation, sales tax, savings APY).
  - `Decision`: the inputs (`Purchase` fields and item name), the results shown (score, verdict, total, saved amount, work minutes), the choice (`waiting` / `skipped` / `bought`), and dates (`createdAt`, `decidedAt`, `waitEndsAt`, notification ID).
- `TabView` with `Tab`: Check, Saved, You.
- Onboarding: four pages (Pay, Essentials, Safety net, Age) and the "You're set" summary built from `Budget`.

## Milestone 3 · Check → Result

- Keypad bound to `AmountEntry`, with `.sensoryFeedback(.selection)` on each key.
- Question sheet with defaults preselected (`Purchase` defaults match the spec). Show `Lifespan.options`.
- Result built only from `Evaluation`:
  - verdict symbol and color, score ring, `ReasonSentence` → String Catalog sentence
  - `TimeCost` for "Your time", the `GrowthProjection` chart, `CostPerUse`
  - `Recommendation` with steps and "Why this first?", `AutomatePlan`
- Display rules: projections in whole dollars (`roundedToDollars`), all other money in cents (`roundedToCents`), percentages whole (`wholePercent`).
- IRA contribution limit: show it only if it was verified on irs.gov in that session, kept in one constant with the year and the source URL. Otherwise leave the number out.

## Milestone 4 · Saved, Waiting, notifications, You

- Saved header from `Decision` rows: skipped this month and all-time (`PriceBreakdown.savedBySkipping`), hours of work kept, and the value at retirement in today's dollars (`SkippedGrowth` and `GrowthProjection`).
- Waiting rows count down with `Text(timerInterval:)`. Ask for notification permission on the first Wait tap only. Category actions: Skip it, Still want it.
- You: a `Form` covering every profile and assumption field, plus "How Worth calculates", generated from the `Scoring` constants so it can't drift from the code, and Reset all data.

## Milestone 5 · Polish

- DEBUG-only `-demoState` launch argument, using the T1 (Think it over), T2 (Skip it), and T8 (Worth it) inputs.
- Screenshots for every screen in light mode, dark mode, and AX5 text, on the smallest and largest iPhone simulators. Save them to `docs/screenshots/`.
- README: running in the simulator, on an iPhone with a free Apple ID, and what a paid account adds.
