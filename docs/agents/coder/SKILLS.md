# Coder Agent Skills

> Read-only reference. New persistent patterns belong in MEMORY.md Key Learnings first; the
> Planner promotes verified patterns here.

## Flutter and Dart

- Prefer small, focused widgets and domain services; avoid deep widget nesting and business logic in
  `build()`.
- Use Riverpod's `StreamProvider` for Drift streams and `StateNotifier`/notifiers for ephemeral UI
  state. Use `FutureBuilder` only for one-shot futures, not ongoing streams.
- Use `async/await` with explicit error handling; never block the UI thread.
- Use local assets for SVG and fonts; no network images, remote fonts, or remote/third-party
  telemetry. Local navigation/screen events are allowed only under D-19/D-24.
- Keep all user-facing strings externalizable for localization (D-11); no hard-coded medical claims.
- Use `const` constructors where practical; dispose controllers/subscriptions correctly.

## Drift / local database

- One DAO/repository per aggregate root; keep SQL out of widgets.
- Use reactive `watch()` queries for UI; use transactions for multi-row operations.
- Version the schema from the first migration; never silently drop user data.
- Use `NativeDatabase.memory()` for in-memory tests and test migrations against real schema
  versions.
- Enforce append-only `zen_transactions`; compute/guard balance and prevent negative spending in
  domain logic.
- Store timestamps in a consistent representation and convert using the app's explicit local-day
  rule.
- Add constraints/indexes where required (e.g., unique milestone key, goal period); document them.

## flutter_svg and avatar

- Use `SvgPicture.asset(path, colorFilter: ColorFilter.mode(color, BlendMode.srcIn))` for active
  tinting; toggle layers by Design's documented stable IDs.
- Never use `SvgPicture.network`.
- Map Drift-derived avatar state to layers in one domain/presentation service; widgets render state
  rather than recomputing thresholds.
- Unknown dimensions render as a defined "not enough data" state, not as failure/zero unless Design
  says otherwise (D-06).

## fl_chart and visualization

- LineChart for trends, BarChart for distributions, RadarChart for four-dimension balance.
- Heatmap may use a `CustomPainter` driven by the weekly muscle-group aggregate.
- Keep scales honest; label axes/legends; do not show weight decimals or calorie burn.
- Load chart data from Drift streams via Riverpod; handle empty/partial data explicitly.

## Zen Coin and rewards

- Append-only ledger: never UPDATE `zen_transactions`; only INSERT.
- Balance = sum/guarded result; do not cache without recomputation/invariant checks.
- Make reward granting idempotent (event keys / milestone keys) to survive re-logging and restarts.
- Exact reward amounts, intensity mapping, weekly attendance, blind-spot-free, and retroactive rules
  come from P1.9/D-07; implement only approved rules.
- Do not auto-award coins/milestones from imported history unless D-09 explicitly approves it.
- Spending must check sufficient balance and record `balance_after` for audit.

## Domain boundaries

- Implement feature modules behind repository interfaces defined in Phase 1.
- Do not add a feature not covered by a valid F-ID.
- Do not invent Zen Stability/aura/recovery formulas; use recorded decisions and examples.
- Use injectable time and avoid date math that ignores daylight-saving/local-day boundaries.
- For nutrition, use the five color tiers and processing/fiber/water/protein-quality dimensions; no
  calories or grams as displayed targets.
- For sleep, normalize quality/recovery inputs exactly per the approved formula; duration is scored
  against the user's target range.

## Analytics and insight UI

- Consume the approved analytics contract/service defined in P1.10/P2.10. Do not recompute metric
  formulas ad hoc in chart widgets or insight cards.
- Render structured insight objects and localized copy keys. Never hardcode causal or medical prose.
- Each insight card shows metric, window, current vs baseline, direction, coverage, and contributing
  action references. Provide a contributor sheet that opens the source log and returns.
- Use `display_state` (`ready`, `insufficient_data`, `no_baseline`, `empty`) and do not shame the
  user for missing data. No data → no trend claim.
- The insight UI is read-only. It must not award coins/milestones, change avatar state, or edit logs.
- Charts F-007 may use analytics-engine values; if the engine is not merged yet, use the approved
  interface/test adapter and verify integration in Phase 3.
- Follow confirmed D-15/D-18: deterministic comparisons only; no causal/association labels; inline
  cards on existing charts/scoreboard/home plus weekly recap; no dedicated Insights tab.
- Local UI events (D-19/D-24) are optional context, never health-outcome evidence. Render them only
  from the approved `context_refs`, label them clearly, and exclude them immediately when disabled
  or purge. Capture only the approved minimal fields; never notes/content/inputs.
- Do not create ad-hoc UI tracking calls outside the approved usage-event service.

## Exercise wiki, taxonomy, and workout-structure UI (PF-007–PF-009)

- Consume the P1.11/P1.12 wiki/evidence dataset, P1.13 visual tokens, and approved D-22–D-30
  standards; do not invent citations, taxonomy IDs, colors, or equipment labels in widgets.
- Each displayed exercise/muscle/equipment entity shows anatomical + common/colloquial names,
  readable summary, equipment variants, body areas, exercise class, claim-level evidence grade,
  verified citation links/attribution, and review date.
- Hotlinks are curated and local: tapping a linked term opens the local wiki entry/sheet with a
  back path; never auto-link common words or fetch wiki content over the network.
- Equipment/class/body-area/format/evidence badges must be color-coded AND labeled with
  text/icons/shapes; maintain contrast, color-blind accessibility, and distinctness from food/avatar
  colors. Do not rely on color alone.
- Offline: names, summaries, tags, and citation metadata render without network. If D-23 permits
  external links, launch the system browser only on explicit tap; never add `INTERNET` to the app
  manifest or perform in-app HTTP.
- No fabricated/placeholder links, diagnosis/treatment claims, or unsupported causal claims. Show
  missing/unverified citation state honestly.
- Workout blocks: straight sets, supersets, circuits; store target/actual sets, reps, load/unit,
  RPE, rest; validate one-exercise supersets, duplicate positions, missing rounds. Keep **exercise
  class** (compound/isolation/etc.) distinct from **block format**. Training load may be displayed
  exactly while body weight remains trend-only.
- Keep the wiki/hotlink/block behavior accessible: semantic labels, focus order, scalable text,
  readable citations.

## Privacy and platform

- Never add `android.permission.INTERNET`; audit merged manifests when adding dependencies.
- No cloud, no remote telemetry, no third-party/remote analytics, no accounts; all data local.
- Use `shared_preferences` only for small settings/caches; not the ledger.
- Local navigation/screen events are allowed only through the D-24 usage-event service; no
  content/notes, no external calls, opt-in/disable/purge.
- Never bundle raw personal profile data; use synthetic fixtures.
- Do not commit signing keys or secrets.

## Testing and delivery

- Write pure-logic unit tests for domain code; use synthetic fixtures and injected clocks.
- Widget tests cover key logging flows, scoreboard, milestones, and avatar state toggles.
- Run `fvm flutter analyze` and `fvm flutter test`; report exact commands/results.
- Keep commits/branches scoped to the assigned task and reference F/B IDs.
- Do not run `wsl --shutdown`, upgrade FVM/Flutter, or merge protected branches.

## Referenced Open-Source Skills (reference only)

- `grimoire-core` engineering/development skills (DeepSeek Harness supported)
- `mythril-agent-skills` testing + git skills
