# Product Specification — Zen Monkey Wellness Simulator

**Version:** 1.0, consolidated from Planner Handoff v2.0  
**Consolidated:** 2026-12-29  
**Status:** Product baseline for Workers. Environment is in [ENV.md](ENV.md); sequencing/gates are in [PLAN.md](PLAN.md); risks are in [RISK.md](RISK.md); agent protocol is in [agents/README.md](agents/README.md).  
**Product name:** Zen Monkey  
**Repository:** `lyndon-bot/chakra`  
**Platform:** Android-only for v1.0  
**Data:** pure local storage; zero runtime network dependency

---

## 1. Product concept

A health-habit simulation game built around a **Zen Monkey** virtual avatar. The user logs
exercise, food colors, sleep, and water. The monkey's appearance evolves as the underlying
four-dimension balance changes; progress is reinforced through an internal “Zen Coin” economy and
philosophical milestones rather than calorie accounting.

Design philosophy:

- **No calorie counting.** Food color tiers and nutrition dimensions replace numeric calories.
- **Balance, not extremes.** Exercise, diet, sleep, and water are weighted equally; excess and
  deficiency both affect **Zen Stability**.
- **Philosophical companionship, not preaching.** Milestones unlock a Zen Awakening card with a
  historical or wisdom-tradition quote plus monkey commentary.

The app is not a medical device and does not diagnose, treat, or prescribe. See §14.

---

## 2. Virtual avatar

Baseline: a seated, meditating monkey in simple monk robes with a calm expression.

| Dimension | Driving data | Visual expression |
|---|---|---|
| **Muscle Definition** | Strength frequency + muscle-group coverage | Shoulder/arm/chest/leg lines become defined |
| **Posture Lightness** | Cardio consistency (body weight is excluded from avatar inputs; D-06) | Abdomen tightens, posture straightens |
| **Coat Luster** | Food-color diversity | Healthy fur/skin sheen |
| **Mental Vitality** | Sleep quality + duration | Clear eyes, steadier posture |
| **Zen Aura** | Composite of the four-dimension balance score | Golden halo, stronger with higher balance |

Constraints:

- Muscle changes must use **anatomically correct muscle-group mapping**.
- Reference projects: `muscle-map` (63 canonical muscle/region entries, 24 groups, 897 exercises) and
  `flutter_body_atlas`, whose stable SVG IDs (for example `latissimus_dorsi_r`) are a public
  contract. The final choice between using the atlas IDs or a custom map is P1.2; IDs must be
  documented before Coder work.
- Use **5 stages** for visual mockups (F-010). The exact stage thresholds and data-to-visual
  mapping are confirmed in D-06 and [SCORING.md](SCORING.md); they must not be invented inside
  widgets.
- Every displayed exercise/muscle/group must expose **anatomical and colloquial names**, a
  readable educational summary, equipment/body-area labels, and verified **educational/
  medical-journal citations** with provenance (PF-007/PF-008; [EXERCISE_WIKI.md](EXERCISE_WIKI.md),
  [MUSCLE_EVIDENCE.md](MUSCLE_EVIDENCE.md)). No fabricated links, placeholders, or medical advice.
- **What the app does not do:** show calorie-burn numbers, display decimal body weight outside
  the Phase 6 owner-directed self-tracking Progress > Body view (D-54), or shame the user for
  missing data. Elsewhere body weight is represented only by trend arrows (↑ ↓ →) and range
  color bands.

The initial profile extract supplied by the Approver is a workout log only. It can partially
inform Muscle Definition and Posture Lightness after normalization; it contains no food-color,
sleep, or water data, so Coat Luster, Mental Vitality, and a true Zen Aura baseline cannot be
derived from it. See [PROFILE_EXTRACT.md](PROFILE_EXTRACT.md).

---

## 3. Exercise programming and tracking

```text
Exercise Entry {
  id, name, category (strength/cardio/flexibility/balance),
  primary_muscles[], secondary_muscles[],
  intensity_level (1-5), default_duration/sets_template
}
```

User programming:

- Create custom workout plans.
- Set target frequency per week and target muscle coverage.
- Log actual duration, RPE 1–10, and notes per workout.

Tracking:

- Weekly frequency per muscle group (heatmap).
- Strength volume trend (no calorie-burn numbers).
- Cardio duration trend.
- Flexibility/balance frequency.

The exercise library is local and preset. Imported history must not silently overwrite the preset
library; canonical exercise mapping belongs to P1.7/PF-004.

---

## 4. Diet system — color nutrition model

Core principle: **no calorie numbers**. Food color tiers plus nutrition dimensions replace them.

| Color | Representative foods | Nutritional contribution | Monkey feedback |
|---|---|---|---|
| **Red** | Tomato, watermelon, strawberry | Lycopene, anthocyanins | Red-toned coat sheen |
| **Orange/Yellow** | Carrot, pumpkin, mango | β-carotene | Eye brightness |
| **Green** | Spinach, broccoli, kale | Lutein, glucosinolates | Posture lightness |
| **Blue/Purple** | Blueberry, purple cabbage, eggplant | Anthocyanins | Mental focus |
| **White/Brown** | Garlic, onion, mushroom, banana | Allicin, selenium, β-glucan | Immunity aura |

Logging:

- Multi-select food colors per meal.
- Processing flag: whole / minimally processed / ultra-processed.
- Optional specific ingredients from a local whole-food library.
- The system calculates a **color diversity score** and a **processing score**.

Tracked nutrition dimensions:

- Protein source quality (no gram counting).
- Fiber richness (low / medium / high).
- Water content.

A meal with **≥3 colors** earns **+5 Zen Coin** (F-003). Exact scoring normalization, the
relationship between processing quality and visual/aura state, and how unknown meal data is treated
are defined in [SCORING.md](SCORING.md): processing quality remains an analytics dimension, not an
avatar input, and unknown values remain unknown.

---

## 5. Sleep and recovery

Logging:

- Sleep onset and wake time (manual; optional Health Connect import is deferred for v1.0).
- Subjective sleep quality 1–5.
- Recovery feeling 1–5.
- Optional pre-sleep screen flag.

Recovery Score:

```text
Recovery Score = 0.4 × Duration + 0.35 × Quality + 0.25 × Recovery Feeling
```

- Duration is scored against the user's **personal target range**, never a fixed 8 hours.
- Quality and recovery feeling are normalized and rounded as defined in [SCORING.md](SCORING.md)
  (D-08 confirmed).
- Sleep crossing midnight must be handled by a local-date rule, not by naive time subtraction.

---

## 6. Water tracking

- One-tap **+1 cup**.
- Cup volume configurable by the user.
- Daily target cups customizable.
- Local-day boundaries determine which day a cup belongs to.
- Hydration target met earns **+5 Zen Coin** (F-005 rule; exact timing/duplicate policy in D-07).
- A hydration feature ID is a coverage gap in the handoff; see PF-001 in PLAN.md §6.1.

---

## 7. Goals and progress

Goal types:

- **Habit**: e.g., log water daily for a period.
- **Trend**: e.g., improve a four-dimension trend over time.
- **Balance**: e.g., improve Zen Stability.

Display:

- Weekly and monthly trend charts.
- Muscle-group heatmap.
- Four-dimension radar chart.
- Chart library: **`fl_chart`** (Line/Bar/Pie/Scatter/Radar; customizable).

Goal CRUD, period rollover, and completion semantics are F-013 and the confirmed D-08 rules in
[SCORING.md](SCORING.md); charts alone do not constitute a complete goals feature.

---

## 8. Internal economy and scoreboard

Currency: **Zen Coin**, stored in an append-only local ledger.

Earning (handoff baseline):

| Event | Reward |
|---|---|
| Workout | 10–30, based on intensity |
| Meal with ≥3 colors | +5 |
| Sleep target met | +10 |
| Hydration target met | +5 |
| Weekly full attendance | +50 |
| Muscle blind-spot-free week | +30 |

Spending:

- Monkey decorations.
- Philosophy Cards: 20–50 Zen Coins.
- Retroactive log: 10 Coins, maximum 2 per week.

Scoreboard:

- Balance score.
- Cumulative earned.
- Streak.
- Per-dimension historical best.

Ledger rules:

- **Append-only** `zen_transactions`; never UPDATE amounts. Only correction entries if needed,
  explicitly defined by D-07.
- Balance = SUM(amount), with a guard so spending can never make the balance negative.
- `balance_after` is for audit; do not use a cached balance that can drift.
- Milestone/attendance/retroactive definitions, intensity-to-reward mapping, timezone, and
  duplicate prevention are D-07 decisions.
- Imported historical workouts must not award retroactive coins or milestones unless expressly
  approved (D-07/D-09).

**D-07 final rules (2026-12-29):** the detailed ledger fields, workout/exercise completion rewards
(Light 10 / Steady 20 / Hard 30), weekly/blind-spot definitions, dedupe, spending guard, and no-
retroactive-history rule are recorded in [ECONOMY.md](ECONOMY.md). The review build implements the
local ledger and workout reward path only; production F-005 activation remains Phase 2.

---

## 9. Milestones and philosophy system

Trigger: an achievement displays a **Zen Awakening Moment** card. The monkey appears in a
“teaching” posture with a speech bubble.

- Library: **50–80 local quotes** with text, source, and 1–2 sentences of modern commentary.
- Tone: wisdom traditions — Eastern Zen, Greek philosophy, Stoicism, pre-Qin Daoism — **not**
  motivational slogans.
- Reference quality: Yunmen's “Every day is a good day.”
- Each milestone has a persistent trigger key so re-logging or restarts do not trigger it twice.

| Trigger | Quote source | Direction |
|---|---|---|
| 7 consecutive four-dimension targets | Laozi / Zhuangzi | Balance, naturalness |
| First full muscle coverage | Aristotle | Whole and parts |
| 100 cumulative workouts | Seneca | Persistence, time |
| 14 consecutive sleep targets | Buddha / Zen | Rest, awakening |
| 30 consecutive days with ≥4 colors | Hippocrates | Food, regimen, and attention |

Quote provenance/licensing and tone are reviewed at P1.8. Do not copy a modern translation without
its license; use public-domain translations or original renderings, with source attribution. The
apocryphal "let food be thy medicine" line is not used; the accepted library anchors this row to
Hippocrates, *On Ancient Medicine* 3 (Q-032) and treats food as regimen and attention, not treatment.

---

## 10. Functional scope and feature gaps

Baseline feature table (F-001..F-010) is maintained in [agents/FEATURES.md](agents/FEATURES.md).
Baseline features:

- F-001 Monkey avatar SVG layered rendering.
- F-002 Workout library + plan creation.
- F-003 Meal color logging + diversity score.
- F-004 Sleep + recovery score model.
- F-005 Zen Coin ledger + scoreboard.
- F-006 Milestone trigger + quote card.
- F-007 Muscle heatmap + radar chart.
- F-008 Drift schema + migrations.
- F-009 GitHub repo + CI pipeline.
- F-010 Monkey five-stage visual mockups.

Known handoff gaps that must be resolved before Phase 2 (see PLAN.md §6.1):

- **PF-001** hydration tracking.
- **PF-002** user profile, onboarding, and settings (personal targets, cup volume, etc.).
- **PF-003** goals CRUD/progress views.
- **PF-004** optional initial workout-history bootstrap.
- **PF-005** local analytics/trend/improvement engine with action provenance.
- **PF-006** action-linked insight cards and weekly recap.
- **PF-007** Exercise Science Wiki, taxonomy, and veracity registry (localized summaries,
  anatomical + colloquial names, equipment/body-area mapping, claim-level evidence grades,
  verified citations, hotlink terms).
- **PF-008** exercise wiki/hotlink and color-coded classification UI.
- **PF-009** workout blocks and load logging (straight sets, supersets, circuits; sets/reps/load).

The **Data Analyst** role was added in planning iteration 2 to own the metric/action contract,
aggregations, trends, improvement, coverage, provenance, and analytics tests
([ANALYTICS.md](ANALYTICS.md)). The **Exercise Scientist** role was added in iteration 3 to own the
exercise/muscle/equipment wiki, veracity/evidence, citations, and hotlink vocabulary
([EXERCISE_WIKI.md](EXERCISE_WIKI.md)). D-13–D-30 were confirmed on 2026-12-29; D-31/D-32
(897-catalog source/license and the E4 evidence exception) were confirmed on 2026-12-29; D-33 (all 63 source regions canonical) and D-34
(development-only INTERNET) are confirmed.

These are proposals until the Approver numbers them. No production code may reference `PF-###`
until then.

---

## 11. Technical architecture decisions

| Decision | Solution | Rationale / constraints |
|---|---|---|
| Local database | **Drift** (SQLite), `drift_flutter` | Type-safe, reactive streams, migrations, multi-table relations |
| Key-value | `shared_preferences` | Preferences, UI state, small caches — never the economy ledger |
| State management | **Riverpod** | Works with Drift streams; compile-time safe; test-friendly |
| SVG | `flutter_svg` | `SvgPicture.asset` with `ColorFilter` for dynamic tinting; assets only |
| Muscle map | `flutter_body_atlas` reference or custom SVG | Stable IDs as public contract; final choice P1.2; preserve attribution/license |
| Charts | `fl_chart` | Line/Bar/Pie/Scatter/Radar; heatmap may use CustomPainter |
| Analytics | Local, read-only analytics/insight layer (Data Analyst) | Aggregates/trends/improvement from explicit user actions plus approved local UI events, with window, baseline, coverage, and provenance; deterministic/no network/AI; see [ANALYTICS.md](ANALYTICS.md) |
| Exercise wiki | Local Exercise Science Wiki + veracity registry (PF-007/PF-008) | Anatomical + colloquial names, readable summaries, equipment variants, body areas, compound/isolation classes, evidence grades/citations, curated hotlinks; no medical advice |
| Workout structures | Straight sets, supersets, circuits with sets/reps/load (PF-009) | Exercise class (compound/isolation) is distinct from block format; training load allowed while body weight stays trend-only |
| Health import | Health Connect (optional) | **Deferred from v1.0** (D-10); no core dependency; requires separate permission/network review |
| Network | **No `INTERNET` permission** | Pure local data; check the merged manifest; no runtime network calls |
| Version pinning | FVM 4.4.1 + Flutter 3.41.9 | See [ENV.md](ENV.md); no untracked upgrades |

Dependency policy: add packages only after checking that they do not require the `INTERNET`
permission or network at runtime. Commit `pubspec.lock` for the app. Any package that auto-merges
`INTERNET` is a release blocker unless removed explicitly.

---

## 12. Data model draft

The following schema is the handoff draft. The accepted P1.4 schema turns it into the Drift schema in
[SCHEMA.md](SCHEMA.md) with migration versioning; that document and the generated Drift code are
normative where this draft is superseded. The P1.10 analytics contract and the
P1.11 exercise wiki/taxonomy contract must be reviewed before P1.4 finalization. The P1.11 schema
requirements in [EXERCISE_WIKI.md](EXERCISE_WIKI.md) §12 and canonical IDs in
[MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md) are normative for the exercise/taxonomy/workout-block
tables; this draft's simplified shapes are superseded where they differ. The Approver confirmed D-21 (sets/reps/load
and nutrition quality fields) and D-19 (local UI events) on 2026-12-29 and requested structured
workout blocks; D-27 confirmed that scope (sets/reps/load/RPE; training load shown, body weight
trend-only). Exact tables/fields are finalized in P1.10/P1.11. It is
intentionally shown as SQL-like draft, not final generated code.

```sql
-- User profile
user_profile(id, name, weight_unit, height_cm, sleep_target_min, sleep_target_max,
             water_target_cups, cup_ml, created_at)

-- Exercise library (preset)
exercises(id, name, category, primary_muscles_json, secondary_muscles_json, intensity_default)

-- Workout plans
workout_plans(id, name, day_of_week, exercise_ids_json, target_sets, target_reps)

-- Workout logs
workout_logs(id, plan_id, exercise_id, duration_min, rpe, notes, logged_at)

-- Meal logs
meal_logs(id, meal_type, color_tags_json, processing_level, whole_food_ratio,
          notes, logged_at)

-- Sleep logs
sleep_logs(id, sleep_start, sleep_end, duration_min, quality_score, recovery_score,
           notes, logged_at)

-- Water logs
water_logs(id, cups, logged_at)

-- Goals
goals(id, type, target_value, current_value, period, active, created_at)

-- Zen Coin transactions
zen_transactions(id, amount, reason, balance_after, created_at)

-- Milestones
milestones(id, key, triggered_at, quote_id, seen)

-- Quote library
quotes(id, text, source, commentary, unlocked, unlock_cost)

-- Monkey appearance state (cache/derived)
monkey_state(id, muscle_profile_json, coat_quality, posture_score, aura_level,
             last_computed_at)
```

Illustrative analytics/wiki/workout additions (exact shape finalized by P1.10/P1.11):

```sql
-- Actual set/rep/load detail or equivalent fields for strength volume (D-21)
workout_logs(..., actual_sets, actual_reps, load_value, load_unit)

-- Non-numeric nutrition dimensions (D-21)
meal_logs(..., fiber_richness, protein_source_quality, water_content)

-- Local-only navigation/screen events, opt-in/disable/purge per D-24
usage_events(id, event_type, screen_id, occurred_at)

-- Exercise Science Wiki, equipment, evidence, and hotlink terms (PF-007)
exercise_entries(id, canonical_name, exercise_class, movement_pattern, summary_key, ...)
exercise_equipment(id, family, subtype, label_key, icon_key, color_token)
exercise_equipment_variants(id, exercise_id, equipment_id, ...)
exercise_wiki_terms(id, canonical_id, term_type, aliases_json, localized_names_json, ...)
exercise_evidence_claims(id, exercise_id, claim_key, grade, caveat_key, last_reviewed)
exercise_citations(id, claim_id, title, authors_or_org, year, journal_or_publisher,
                   doi_or_url, source_kind, takeaway_key, last_verified)

-- Workout structures and load logging (PF-009; class != block format)
workout_blocks(id, plan_id, block_type, order_index, rounds, notes)
workout_block_items(id, block_id, exercise_id, variant_id, order_index,
                    target_sets, target_reps_min, target_reps_max,
                    target_load_value, target_load_unit, target_rpe, rest_seconds)
workout_set_logs(id, workout_log_id, set_index, reps, load_value, load_unit, rpe)
```

Required implementation notes:

- `color_tags_json` stores color arrays; validate against the five color tiers.
- `muscle_profile_json` is a 7-day rolling aggregate from `workout_logs`; derive it in one domain
  service. Do not use it as the source of truth for workouts.
- `zen_transactions` is append-only and auditable; balance is recomputed or guarded from the sum.
- `quotes.unlocked` supports spending; do not conflate unlock state with milestone trigger state.
- `usage_events` is local-only, minimal, opt-in/disable/purge-controlled; no notes, inputs, content, or
  network. It provides context, never proof of a health outcome (P-014).
- Exercise/muscle wiki records carry anatomical + colloquial names, readable summaries, equipment
  variants, body areas, classification, evidence grades, attribution, links, and verification
  dates; no fabricated citations or medical advice (P-015/P-016, [EXERCISE_WIKI.md](EXERCISE_WIKI.md)).
- `workout_blocks` records **structure** (straight set/superset/circuit); `exercise_entries.exercise_class`
  records **compound/isolation/etc.** Do not conflate them. A block item targets sets/reps/load;
  per-set logs record actual reps/load. Training load is allowed; body weight remains trend-only.
- Hotlink terms are curated, localized, and point to canonical local wiki entries; no network or
  automatic broad auto-linking.
- `milestones.key` is unique/idempotent; persist trigger keys to prevent double triggers.
- Timestamps must be stored unambiguously and interpreted using an explicit local-day rule.
- P1.4 must add indexes/constraints (e.g., no negative-balance transaction path, uniqueness for
  milestone keys) and document migration strategy.

---

## 13. Repository and delivery conventions

- Repository layout and branch conventions follow the handoff; see PLAN.md §7.
- `main` is release-only and Approver-merged. `develop` is integration.
- PRs require linked Issue, Feature/Bug ID, test results, UI evidence where applicable, and
  Approver sign-off.
- Every change references `Feature: F-###` or `Bug: B-###`.
- CI runs `flutter analyze` and `flutter test` on Flutter 3.41.9 / JDK 17.
- Release is an APK built with `flutter build apk --release`; no `INTERNET` permission.
- App identity (D-03): applicationId `com.lyndonbot.zen_monkey`, label “Zen Monkey”, Dart package
  `zen_monkey`. If the Approver changes this, update `docs/DESIGN.md` and CI before P1.0.

---

## 14. Platform constraints and non-goals

Requirements:

- Android-only for v1.0; target/compile SDK per plan (D-02); AVD `Pixel_8_API_34`.
- Local-only: Drift + `shared_preferences`; no network, no cloud, no account, no analytics. The D-58 Bluetooth room is local peer-to-peer and creates no account or internet flow.
- No `android.permission.INTERNET` in the merged release manifest/APK. Flutter debug/profile tooling manifests retain the standard development-only permission for hot reload/VM service (D-34); these are not shipped.
- No calorie numbers; no decimal body weight display outside the D-54 self-tracking view; no calorie-burn numbers.
- No medical claims, diagnosis, or treatment; this is a habit simulator.
- Respect privacy: personal health history is local and is not committed or sent anywhere.

Non-goals for v1.0 unless separately approved:

- iOS, web, desktop targets.
- Health Connect or any device-health integration (D-10).
- Cloud sync, backup/export, multi-user accounts, or social features. **D-58 separately approves paired-phone Bluetooth shared-workout rooms**; these remain local peer-to-peer and never add accounts, cloud sync, or `INTERNET`.
- Calorie databases, macro gram counting, calorie-burn estimates.
- Weight display in decimals (except D-54's self-tracking view) or weight-loss prescriptions.
- The pelvic-floor reference screenshot found on page 1 of the supplied PDF. It is reference
  material, not a logged session or an approved feature.
- Remote/LLM-generated narratives, causal claims, labeled association statistics, medical advice,
  population norms, network/cloud/external telemetry, or third-party tracking.
- Unsupported strength-volume or nutrition-quality claims; D-21 is approved, so P1.4/P1.10 must
  add the fields rather than ship placeholders.

Health Connect is listed as optional in the handoff, but the plan defers it to avoid unnecessary
permissions/network dependencies. That deferral is explicit (D-10), not an omission.

---

## 15. Open product decisions

The authoritative decision table is in [PLAN.md §6](PLAN.md#6-open-decisions). D-05, D-06, D-07,
D-08, D-09, and D-31/D-32 are resolved (D-06/D-08 confirmation is in
[SCORING.md](SCORING.md)). D-13–D-30 were confirmed on 2026-12-29:
in-app analytics, Data Analyst engine/tests, deterministic provenance-only comparisons,
prior-window + personal-target baselines, all listed metrics, inline + weekly-recap surfaces,
opt-in local navigation/screen events, Data Analyst profile ownership, schema additions, all 897
exercises + 24 groups/63 canonical muscle regions, claim-level E1–E4 veracity, 1 journal + 1 institutional source
per supported claim, equipment-family color + labels/icons, supersets/circuits with sets/reps/load/
RPE (training load shown, body weight trend-only), English + Spanish, curated term hotlinks, and
Exercise Scientist content ownership with Coder implementation. D-01–D-03 are defaults already
applied in this plan; the Approver may override them before the relevant task. D-04, D-10, D-11,
and D-12 affect later gates (D-11 now English + Spanish per D-28).

Until the Approver approves the feature proposals, do not assume that hydration, profile/settings,
goals CRUD, PDF import, analytics engine, insight cards, exercise wiki, citation features, or
workout-block features are numbered features.

---

## 16. Local data analysis and insights

The product's data analysis is local, read-only, and derived from explicit health/economy actions
plus approved local UI events. The working contract is [ANALYTICS.md](ANALYTICS.md); key points:

- **Aggregations:** metric values over local day, 7-day rolling, calendar week, and calendar month
  windows (P1.10 finalizes the exact set).
- **Trends:** confirmed prior equal-length window plus the user's personal target; below minimum
  coverage is `insufficient_data`.
- **Improvement:** movement toward the user's own target or positive personal change, with an
  approved sign per metric; no population norms or medical judgments.
- **User-action and context linkage:** every aggregate/insight carries contributing `action_refs`
  (source row type + ID) for an inspectable contributor view. Local navigation/screen events may
  provide separately labeled context under D-19/D-24, never replacing health logs or proving a
  health outcome.
- **Data quality:** coverage (observed vs expected) and states such as
  `insufficient_data`/`no_baseline`; missing data is never zero.
- **Insights:** deterministic structured objects with metric, window, baseline, direction,
  coverage, action refs, copy keys, and optional context refs. No remote/local LLM, causal,
  association, or medical claims.
- **Read-only:** analytics does not award Zen Coins, unlock milestones, change the avatar, or edit
  logs. It consumes approved domain formulas and does not duplicate them.
- **Surfaces:** confirmed D-18 — inline cards on existing charts/scoreboard/home plus a weekly
  recap card; no dedicated Insights tab in v1.0.
- **Metrics:** confirmed D-17 — workout (sessions, cardio minutes, muscle coverage, strength
  volume), sleep/recovery, nutrition (color diversity, processing, fiber/protein-source/water
  quality), hydration, Zen Coin/streaks/goals, and avatar/Zen Stability.

Confirmed data additions: actual sets/reps/load and nutrition-quality fields (D-21), local
usage-event storage with opt-in/disable/purge (D-19/D-24), and exercise/muscle wiki/evidence/equipment
data. P1.10 and P1.11 define the exact schema; P1.4 implements it. No field is a placeholder.

### 16.1 Muscle citations

Muscle naming, citations, readable summaries, and body-area mappings are part of the Exercise
Science Wiki (§17). The [MUSCLE_EVIDENCE.md](MUSCLE_EVIDENCE.md) appendix is maintained by the
Exercise Scientist; D-22/D-23 and D-25–D-29 set scope/evidence rules.

The **Data Analyst** role does not replace Coder-owned screens, Infra-owned schema, or the
Approver's authority over product rules. D-14 confirmed it owns analytics engine/tests; Coder owns
UI. The analytics contract must be approved before P1.4 schema finalization.

---

## 17. Exercise Science Wiki, taxonomy, and workout structures

The **Exercise Scientist** owns a local, localized, summarized wiki of exercises, muscles,
equipment, body areas, terms, and evidence. Full contract: [EXERCISE_WIKI.md](EXERCISE_WIKI.md).
Scope is confirmed as **all 897 reference exercises**, 24 muscle groups, and 63 canonical muscle/region entries,
in **English + Spanish**, with claim-level E1–E4 veracity. Key requirements:

- **Local + hotlinked:** wiki entries and metadata work offline; curated words/aliases in app copy
  link to local wiki entries, with a back path and related terms. No network fetch; external-link
  hand-off is D-23.
- **Names:** anatomical and common/colloquial names together (muscles, groups, exercises, and
  equipment labels).
- **Equipment taxonomy:** selectorized/plate-loaded machines, cable stacks, Smith/guided machines,
  free weights (barbell/dumbbell/kettlebell/plates), weighted calisthenics, bodyweight/calisthenics,
  bands/suspension, cardio machines, and conditioning/functional equipment. Each exercise records
  its applicable equipment variants, not one default.
- **Exercise class vs structure:** compound/isolation/cardio/mobility/balance are exercise classes.
  Straight sets, supersets, and circuits are workout structures/blocks. They must never be modeled
  as the same thing.
- **Sets, reps, load:** plans have blocks with target sets/reps/load (or RPE) and actual logs record
  per-set reps/load/unit/RPE. Confirmed D-27: training load may be displayed/stored exactly;
  **body weight** remains trend arrows/range bands only.
- **Body areas:** primary/secondary muscles and labeled body-region chips/muscle map; no color-only
  encoding.
- **Veracity:** confirmed claim-level evidence grades (E1 strong, E2 moderate, E3 limited, E4
  insufficient) with citation links, limitations, and review dates. No opaque “truth percentage,”
  universal “best exercise” claims, or medical clearance (D-25).
- **Citations:** verified educational and medical-journal sources with title/source/year/provenance
  and readable summaries; no fabricated/placeholder links or unreviewed wellness blogs (D-23).
- **Color + labels:** equipment/class/body-area/format/evidence badges are color-coded **and**
  labeled with text/icons/shapes; palettes must be accessible and distinct from food/avatar
  semantics (D-26, P1.13).
- **No medical advice:** educational content only; no diagnosis, treatment, rehabilitation
  prescription, or guaranteed outcome. Exercise Scientist content does not replace clinician care.

Confirmed ownership/tasks: P1.11 contract, P1.12 full 897-exercise EN/ES dataset, P1.13 visual
system; P2.12 wiki/hotlink/classification UI; P2.13 workout block/load UI; PF-007–PF-009.
D-22–D-35, D-05, and D-09 are confirmed; F-014 is inactive and F-011–F-019 are approved. Data Analyst consumes canonical
IDs; Coder implements UI/data layer; Infra owns schema; Design owns visual tokens; Exercise
Scientist owns content/rubric/contracts.
