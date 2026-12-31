# Tester Agent Skills

> Read-only reference. New persistent patterns belong in MEMORY.md Key Learnings first; the
> Planner promotes verified patterns here.

## Test planning

- Write `docs/TEST_PLAN.md` around risk, not only coverage: core economy/economy invariants,
  milestone idempotency, recovery formula, color diversity, local-day behavior, avatar state,
  migrations, and offline constraints.
- Define "core logic" explicitly (pure domain/use cases) and document exclusions (generated code,
  platform glue). Target ≥70% core-logic line coverage.
- Test against approved decisions D-05–D-09; where no rule exists, raise a B-ID/blocker rather than
  inventing expected behavior.
- Build test data from synthetic fixtures only.

## flutter_test

- Unit-test domain services with `test`/`flutter_test`; mock repositories with `mocktail`.
- Widget tests: pump the smallest realistic widget tree; use `pumpAndSettle` carefully; verify
  semantic labels and no-color-only error signaling.
- Golden tests only if the design system is stable and screenshot review is part of the process.
- Use `addTearDown` for Riverpod containers/DB closes.

## Drift in-memory DB

- Use `NativeDatabase.memory()` for DB tests; create a fresh database per test.
- Test CRUD, reactive stream updates, transactions, constraints, and migrations between real schema
  versions.
- Verify append-only behavior for `zen_transactions` and the no-negative-balance invariant.
- Verify unique milestone trigger keys and idempotency under re-logging/restarts.

## Integration and device tests

- `integration_test` on `Pixel_8_API_34`; run the end-to-end journey with airplane mode enabled:
  log workout → see avatar/score changes → earn spendable Zen Coin → scoreboard → milestone card →
  no duplicate trigger.
- Verify the merged manifest/APK has zero `android.permission.INTERNET` (`aapt dump permissions` /
  `apkanalyzer`).
- Confirm no runtime network dependency; inspect dependencies if needed.
- Save device/emulator log snippets only when they contain no personal data.

## Boundary and adversarial tests

- Empty/partial data; first-run/onboarding; missing meals/sleep/water; unknown avatar dimensions.
- Streak breaks, week boundaries, local midnight, DST, month/year rollover, retroactive cap.
- Negative-spend attempts, concurrent awards, duplicate milestone triggers, balance recomputation.
- Weight display must never show decimals; food UI must never show calories.
- Imported history must not auto-award coins/milestones unless the approved rule says so.
- Migration from prior schema versions and rollback/failure behavior.

## Analytics verification

- Independently reconcile each aggregate against source rows (counts, sums, denominators, ratios,
  rounding) and verify explicit-action provenance links.
- Test all approved windows/baselines: local day, 7-day rolling, calendar week/month, partial
  windows, previous equal-length baseline, target baseline, and no-baseline cases.
- Verify coverage status and `insufficient_data`; missing data must not become zero or a trend.
- Verify read-only behavior: computing/showing an insight cannot change coin balance, milestones,
  avatar state, or logs.
- Test deletion/edit invalidation, action-ref drill-through, imported-history separation, and no
  duplicate/competing scoring formulas.
- Check copy/UI for causal, medical, shaming, calorie, and decimal-weight language; verify localization
  keys and no embedded prose.
- Verify local UI events follow D-24: only minimal fields (screen ID/time; no notes/inputs/content),
  local-only, disabling capture removes it, purge removes rows and analytics context, and zero network
  permission/third-party calls. No other analytics event tables.
- Validate every displayed exercise/muscle/equipment entity against D-22–D-30: anatomical +
  colloquial names, readable summary, equipment variants, body areas, exercise class, required
  educational/medical-journal citations, evidence grade, complete provenance and `last_verified`,
  no fabricated/placeholder links, no medical advice. Verify on every surface.
- Verify curated hotlinks (term→wiki, back path, no false positives, missing-translation/alias
  fallback), color+label/icon accessibility, and that no color is the sole carrier of meaning.
- Verify workout blocks: straight set/superset/circuit validation, target/actual sets/reps/load/
  unit/RPE, and that exercise class (compound/isolation) is never conflated with block format.
- Confirm external citation link opening is an explicit browser hand-off only (if D-23 allows it)
  and the app still has no `INTERNET` permission.

## Reporting and verification

- Use the worker return format; reference every Feature/Bug ID.
- `Tests run` includes commands and outcomes; include coverage summary.
- Defects get a B-ID with reproduction steps; verification includes evidence.
- Mark bug `done` only after Tester/Approver verification; leave closed bugs in BUGS.md.
- The test report states pass/fail recommendation and any unresolved non-blocking risks.

## Privacy and sign-off

- No unapproved raw personal profile data in tests, fixtures, logs, screenshots, or reports. The D-39 public starter JSON is the sole approved exception.
- Use synthetic and aggregate data.
- Testers may sign off features/bugs but the Approver owns gate sign-offs and release.
- Do not edit production code merely to make a test pass; return a defect to Coder.

## Referenced Open-Source Skills (reference only)

- `grimoire-core` engineering/development skills (DeepSeek Harness supported)
- `mythril-agent-skills` testing + git skills
