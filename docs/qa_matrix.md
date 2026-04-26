# MindGate MVP — QA Matrix & Acceptance Criteria

This document is the Phase-1 release gate. Every row must have a deterministic
pass/fail result on real hardware before we tag the build as ship-ready. For
automated coverage see `test/` (the unit tests validate the invariants called
out below).

## 1. Platform build matrix

| Platform       | Mode (runtime)                       | Expected behavior                                                                                                                                                              |
| -------------- | ------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Android 10+    | `BlockingMode.accessibility`         | Real blocking via Accessibility + overlay + usage-stats. Launching a gated package opens the challenge activity within < 600ms.                                                |
| iOS 16+ (ent.) | `BlockingMode.screenTime`            | Family Controls permission requested; selected apps are gated through the ManagedSettings shield. MindGate only *reports* the shielded state — it does not bypass the OS gate. |
| iOS 16+ (no)   | `BlockingMode.simulated` ("practice" | UI reframes clearly as Practice Mode. No claim of OS-level blocking. Challenges still run so the brain-training loop remains useful.                                           |
| Any            | Offline / Firebase unreachable       | App must boot, sign in anonymously (local fallback UID), record stats locally, and sync opportunistically once the network returns.                                            |

## 2. Permission & onboarding QA

- **ONB-1** — First launch lands on splash for ≥ 320 ms, then onboarding (if
  `onboarding_done == false`).
- **ONB-2** — Onboarding copy adapts per `BlockingMode` (accessibility vs
  screenTime vs simulated) — verify all three strings render correctly.
- **PERM-1** — On Android, the permissions screen reports live status for
  Accessibility, Overlay, and Usage Stats; each row opens the correct system
  screen.
- **PERM-2** — On iOS with entitlements, tapping "Request Family Controls"
  surfaces the native permission sheet and updates status on return.
- **PERM-3** — If any required permission is missing, splash routes to
  `/permissions` instead of `/home` for `accessibility` / `screenTime` modes.
  `simulated` mode must skip this hop entirely.

## 3. Challenge loop acceptance

- **TSR-1** — Every generated teaser satisfies
  `5s ≤ timeLimit ≤ 10s`, `2 ≤ choices ≤ 4`, `0 ≤ correctIndex < choices.length`.
  Covered by `teaser_registry_test.dart` (`produces teasers within the required 5-10 second time window`).
- **TSR-2** — Same `TeaserType` is never dealt back-to-back when all three
  generators are registered. Covered by `teaser_registry_test.dart` (`does not deal the same teaser type twice in a row`).
- **TSR-3** — A `preferredType` is honored across every subsequent call.
  Covered by `teaser_registry_test.dart` (`honors a preferred type even across multiple calls`).
- **LOOP-1** — Selecting an answer auto-submits after ~260 ms; tapping a
  different answer within that window cancels and re-arms the auto-submit.
- **LOOP-2** — On a correct answer the challenge screen resolves and the app
  grants an `AppConstants.unlockGrace` window on the native blocker before
  routing home.
- **LOOP-3** — On incorrect / timeout the resolved screen highlights the
  correct choice and shows the teaser's `explanation` when present.
- **LOOP-4** — A skip and a token-unlock both grant the same unlock-grace
  window and stat-record appropriately (`totalSkips++` vs
  `unlockTokens--`).
- **LOOP-5** — The resolved screen offers "Try another" which re-enters the
  loop without popping back to home.

## 4. Adaptive difficulty acceptance

- **ADP-1** — With `adaptive_difficulty` enabled and ≥ 4 recent outcomes, a
  success ratio ≥ 0.75 promotes the next challenge by one tier.
  Covered by `adaptive_difficulty_test.dart` (`promotes after a dominant streak of successes`).
- **ADP-2** — A success ratio ≤ 0.35 demotes by one tier, but never below
  `easy`. Covered by `adaptive_difficulty_test.dart` (`demotes after a dominant streak of failures`, `never demotes below easy`).
- **ADP-3** — Never promotes past `hard`. Covered by `adaptive_difficulty_test.dart` (`never promotes past hard`).
- **ADP-4** — Disabling the setting freezes the effective difficulty at the
  user's chosen difficulty. Covered by `adaptive_difficulty_test.dart` (`respects the enabled flag`).
- **ADP-5** — UI shows the "Auto-tuned" pill whenever the effective difficulty
  differs from the user's configured difficulty.

## 5. Stats & sync acceptance

- **STAT-1** — Unlock success increments `totalUnlocks`, `currentStreak`
  (per day), `estimatedMinutesSaved`, and `xp` with the difficulty's
  `xpMultiplier` applied.
- **STAT-2** — Skip path increments `totalSkips` and resets the day's streak
  if this was the only unlock of the day.
- **STAT-3** — Local Hive write precedes the Firestore upsert. The app must
  stay responsive even when `FirestoreStatsDataSource.available == false`.
- **STAT-4** — On a fresh install with an existing remote document, the
  hydrate pass merges remote values into local via `UserStatsModel.mergeWith`.
  Verify no counter regresses. Covered by `user_stats_model_merge_test.dart` (`takes the larger counter for monotonic fields`).
- **STAT-5** — Re-login never hands out free tokens — the merged token balance
  is the lower of the two sides. Covered by `user_stats_model_merge_test.dart` (`keeps the smaller token budget to prevent re-login abuse`).
- **STAT-6** — `lastUnlockDateMs` is the max of both sides; null-safe.
  Covered by `user_stats_model_merge_test.dart` (`takes the most recent timestamp and tolerates nulls`).
- **STAT-7** — Badge IDs are unioned, not replaced. Covered by `user_stats_model_merge_test.dart` (`unions badge ids without duplicates`).

## 6. Telemetry acceptance

- **TEL-1** — Starting a challenge emits `challenge_started` with
  `{type, difficulty, effective_difficulty, auto_tuned, package}`.
- **TEL-2** — Resolving a challenge emits `challenge_resolved` with
  `{outcome, type, difficulty, time_to_solve_ms, package}`.
- **TEL-3** — A successful unlock (answer, skip, or token) emits
  `unlock_granted` with `{package, used_token, was_skipped}`.
- **TEL-4** — Consuming a token emits `token_consumed` with the remaining
  balance.
- **TEL-5** — `DebugTelemetry.recent` is capped at 64 events.

## 7. Navigation robustness

- **NAV-1** — Rapid-fire `blockedAppEventProvider` events for the same package
  within 800 ms must route to `/challenge` exactly once (see
  `MindGateApp._shouldRoute`).
- **NAV-2** — Deep link intents from the native side follow the same dedupe
  window as blocker events.
- **NAV-3** — After a successful challenge, the back button from home does
  not reopen the challenge page.

## 8. UX quality bar

- **UX-1** — Dark mode is the only theme. No light-mode bleed-through.
- **UX-2** — Home "Protection status" banner reflects the true current
  `BlockingMode` and app-selection count.
- **UX-3** — All buttons have haptic feedback tied to outcome (selection /
  medium / heavy / light).
- **UX-4** — No text on any primary surface truncates at the 320 px width
  breakpoint.
- **UX-5** — All four core screens (Onboarding, App Selection, Challenge,
  Stats) animate in under 400 ms from route entry.

## Definition of Done for Phase 1

- All rows above marked PASS on at least one Android device and one iOS
  device (entitled or fallback).
- `flutter test` is green.
- `flutter analyze` reports zero warnings.
- Onboarding / permissions / home / app-selection / challenge / stats all load
  offline with no Firebase connectivity.
