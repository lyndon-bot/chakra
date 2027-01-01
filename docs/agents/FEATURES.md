# Feature Definitions

**Authority:** Approver-approved feature baseline from Planner Handoff v2.0, consolidated
2026-12-29; PF-001–PF-009 were approved and numbered F-011–F-019 on 2026-12-29. Product details are in [SPEC.md](../SPEC.md).  
**Rules:** Every worker return and production change states `Feature: F-###`. Status transitions are
`pending` → `in_progress` → `review` → `done`; `done` requires Tester or Approver sign-off. New
features must be proposed by the Planner, approved by the Approver, and then numbered. Former proposal
labels PF-001–PF-009 are aliases for F-011–F-019; production code uses F IDs.

## Approved features

| ID | Feature | Owner | Status | Acceptance Criteria |
|---|---|---|---|---|
| F-001 | Monkey avatar SVG layered rendering | Coder | pending | 5 dimensions toggleable by data |
| F-002 | Workout library + plan creation | Coder | pending | CRUD + muscle mapping |
| F-003 | Meal color logging + diversity score | Coder | pending | ≥3 colors = +5 Zen Coin |
| F-004 | Sleep + recovery score model | Coder | pending | Formula: 0.4/0.35/0.25 |
| F-005 | Zen Coin ledger + scoreboard | Coder | pending | Append-only, no negative |
| F-006 | Milestone trigger + quote card | Coder | pending | No duplicate triggers |
| F-007 | Muscle heatmap + radar chart | Coder | pending | fl_chart integration |
| F-008 | Drift schema + migrations | Infra | pending | All entities covered |
| F-009 | GitHub repo + CI pipeline | Infra | pending | analyze + test pass |
| F-010 | Monkey 5-stage visual mockups | Design | pending | SVG assets delivered |

Status legend: `pending` (not started), `in_progress`, `review`, `done`. P0.8 and planning docs are
not product features and are tracked in PROGRESS.md.

## Approved features — F-011–F-019 (formerly PF-001–PF-009)

Approved 2026-12-29. F-014/runtime import is inactive per D-09. See PLAN.md D-05 and §6.1.
**Review-only exception (D-35):** `review/phase1-ci-wiki` may show a local session-level mapping of the supplied journal in the review build; this does not activate F-014, add production import, or permit raw data in Git, CI, docs, or screenshots.
**First production profile (D-37/D-39):** the supplied journal is the first-profile source; the mapped JSON is approved as public bundled starter data, while the raw PDF and imported profiles remain local-only. F-014 production import remains a separate task.
**Review import (D-38):** the review Account area can import a local profile-mapping JSON via the system file picker and store it in on-device app support. This is not production F-014 activation; no data enters release assets.
**Owner import (P2.14/D-50, 2026-12-30):** F-014 is reactivated only for the explicit production owner journal import on `feature/owner-journal-import`: local file picker, preview/confirmation, imported dated sessions earning scoped D-07 workout rewards and ledger streak; ordinary imported/starter history stays excluded. See [P2.14_OWNER_IMPORT.md](../P2.14_OWNER_IMPORT.md).

| ID | Feature | Owner | Status | Acceptance Criteria | Source |
|---|---|---|---|---|---|
| F-011 (from PF-001) | Hydration tracking | Coder | pending | One-tap +1 cup; configurable cup volume and daily target; local progress; correct local-day rollover | SPEC §6 |
| F-012 (from PF-002) | User profile, onboarding, and settings | Coder | pending | Local profile; personal sleep range; water target/cup volume; weight unit; edit/reset settings; no network | SPEC §5–§7, §12 |
| F-013 (from PF-003) | Goals and progress views | Coder | pending | Goal CRUD for habit/trend/balance; weekly/monthly progress; radar/heatmap composition; period rollover | SPEC §7 |
| F-014 (from PF-004) | Initial workout-history bootstrap | Coder (runtime); Data Analyst (data spike) | review | Optional local import of reviewed normalized history; no raw PDF in repo; no automatic coins/milestones without approval. **D-50 owner-scoped reactivation (P2.14):** local file-picker import with preview/confirm; owner-authorized imported dated sessions earn D-07 workout rewards/ledger streak; ordinary imported/starter history, weekly/milestone/avatar effects remain excluded | APPROVER input; PROFILE_EXTRACT.md; D-50/P2.14 |
| F-015 (from PF-005) | Local analytics and trend engine | Data Analyst | pending | Deterministic local aggregation/trend/improvement engine over explicit user actions and approved local UI events; outputs metric, window, baseline, coverage, and action refs; all selected metrics; read-only/no network; no duplicate domain formulas; first-profile baseline trend report | ANALYTICS.md; decisions D-13–D-21/D-24 |
| F-016 (from PF-006) | Action-linked insight cards | Coder | pending | Inline cards + weekly recap; metric, window, current vs baseline, coverage, and tappable contributing actions; no causal/medical claims; insufficient/unknown states; localization-ready copy keys | ANALYTICS.md; decisions D-15/D-18 |
| F-017 (from PF-007) | Exercise Science Wiki, taxonomy, and veracity registry | Exercise Scientist (content/rubric) + Design (names/summaries) | pending | Local EN/ES wiki for all 897 reference exercises, 24 groups, 63 canonical muscle/region entries, equipment families/subtypes, and terms; anatomical + colloquial names; readable summaries; equipment variants; body areas; compound/isolation classes; claim-level E1–E4 grades + 1 journal + 1 institutional source per supported claim, provenance/review dates; hotlink term registry; no app network/medical advice | [EXERCISE_WIKI.md](../EXERCISE_WIKI.md); D-22–D-30 |
| F-018 (from PF-008) | Exercise wiki/hotlink and classification UI | Coder | pending | Local EN/ES wiki sheets; curated term-ID/alias hotlinks; equipment-family color + labels/icons/shapes for class/body area/block/evidence; search/filters; citations/attribution; offline-readable; explicit browser handoff per D-23 without app `INTERNET` permission | [EXERCISE_WIKI.md](../EXERCISE_WIKI.md); D-22–D-30 |
| F-019 (from PF-009) | Workout blocks and load logging | Coder | pending | Straight sets, supersets, circuits; target/actual sets, reps, load value/unit, RPE; validation; exercise class distinct from block format; training load allowed while body weight stays trend-only | [EXERCISE_WIKI.md](../EXERCISE_WIKI.md) §3.3; D-27 |

Additional known gaps/decisions:

- F-018 extension (P2.15 body-image exercise search) is implemented on
  `feature/body-image-search` pending review: offline tap-a-body/muscle-group filtering and an
  affected-area body map using canonical 24-group IDs and approved group-level assets; target-only
  default with explicit supporting mode; no network/camera/photo-recognition/ML. See PLAN.md and
  `P2.15_BODY_IMAGE_SEARCH.md`.
- `quotes` content and tone are covered by F-006 and P1.8, but quote provenance/licensing must be
  documented and approved before they ship.
- Health Connect is listed as optional in the handoff but deferred from v1.0 (D-10); it is not a
  feature ID and must not create permissions or network dependencies.
- The pelvic-floor image in the supplied PDF is not an approved feature.
- Goals UI may overlap F-007 (charts); F-013 (from PF-003) covers goal CRUD and period/completion
  behavior, while F-007 covers chart rendering.
- The **Data Analyst** role (planning iteration 2) owns user analytics; the **Exercise Scientist**
  role (iteration 3) owns the exercise wiki/taxonomy/evidence. Exercise Scientist owns
  [EXERCISE_WIKI.md](../EXERCISE_WIKI.md) and the [MUSCLE_EVIDENCE.md](../MUSCLE_EVIDENCE.md)
  appendix; Data Analyst consumes canonical IDs.
- P1.11/P1.12 (exercise contract/dataset), P1.13 (visual system), and P1.10 (analytics) must be
  approved before P1.4 schema finalization and F-015–F-019 dispatch. D-13–D-32, D-05, and D-09 were
  resolved on 2026-12-29; F-014/import remains inactive.
- F-017–F-019 require verified educational/medical-journal citations, anatomical + colloquial
  names, readable summaries, equipment/body-area/classification labels, color+label accessibility,
  and explicit hotlink/workout semantics; no placeholders, fabricated links, or medical advice.
- Analytics outputs are read-only. They must not be used to award coins/milestones or drive avatar
  state outside the approved domain layer (P-012).
- Local navigation/screen events are confirmed D-19/D-24: **off by default, opt-in**, screen
  ID/time only, purge on disable, no content/notes/network. They are context, not health-outcome
  evidence.
- F-017/F-018/F-019 require verified educational/medical-journal citations, anatomical +
  colloquial names, readable summaries, equipment/body-area/classification labels, and provenance;
  no placeholders, fabricated links, or medical advice (P-015/P-016).
- The 2026-12-29 exercise-detail review prototype (897 maps, target/supporting groups, training-load
  growth, saved Light/Steady/Hard tiers, same-target hot swap) is review-only under D-40–D-43.
  Production F-ID scope (likely an extension of F-018/F-019 and analytics) is still to be proposed
  and approved before shipping. Saved tiers are user tags, not automatic difficulty; growth is
  training-load progress, not muscle size.
- D-07 is resolved for the final Zen Coin rules in `docs/ECONOMY.md` (2026-12-29). The review build
  implements the append-only local ledger and workout/exercise completion as the only live reward
  trigger; F-005 production screens, spending, meal/sleep/hydration/weekly/blind-spot triggers, and
  the Drift-native ledger remain Phase 2 work. D-44–D-46 cover the how-to, monkey-preview, and
  review-economy scope.

## Feature/Bug reference rule

- Use `Feature: F-###` for feature work.
- Use `Bug: B-###` for defect fixes; if a fix also implements a feature, list both.
- A feature can move to `done` only after Tester or Approver verification; code completion alone is
  not sign-off.
- No worker may create an F-ID. Return proposed features to the Planner.

## Owner-approved feature wave (2026-12-31; F-020–F-035)

The owner requested this wave during the Phase 8 facelift review, approved the safe-first sequence
and the scoped decisions recorded in [PHASE8_PLAN.md](../PHASE8_PLAN.md), and the Planner allocated
IDs F-020–F-035. The first batch (F-020/F-021/F-023/F-029/F-033) is implemented with Tester
sign-off (**done**); the remaining approved work is phased as documented. High-risk medical/ML claims remain prohibited.

- **F-020** (first batch; Tester done) haptic-first feedback service (no custom audio near-term).
- **F-021** (first batch; Tester done) logged-activity confirmation + authoritative points/balance reveal.
- **F-022** (batch 3; Tester done; final 1.2.0+15 candidate; local-only, opt-in, 08:00 device-local, inexact, no boot catch-up; P1.8 content/legal/ES gates remain) local daily-wisdom notification.
- **F-023** (first batch; Tester done) muscle-group training-load/volume drill-down (not muscle-size claim).
- **F-024** (Phase 8A core implemented; Tester-reviewed via Phase 8A/batch reviews) immersive active-exercise focus.
- **F-025** (batch 2; Tester done) previous-performance autofill + contextual exercise suggestions.
- **F-026** (batch 2; Tester done) quick plan/start/mark-set executor.
- **F-027** (owner-approved 2027-01-01; Tester PASS at `dba899e` 2027-01-01; published in v1.3.0 production release (2027-01-01)) automatic set timing: schema v5 `timing_active_ms` + `workout_rep_timings`, explicit Start set and optional Mark rep, foreground-active monotonic time, completed new sets only, no app-kill resume, no per-rep sensor inference, storage only until a timing analytics contract is approved. D-69; 974 integrated tests passed. Tester noted rep-timing rows clear when edited reps no longer match the stored count (dba899e).
- **F-028** (batch 2; Tester done within approved non-medical scope; owner threshold/copy/legal gates remain) form/injury-risk warnings.
- **F-029** (first batch; Tester done; scoped local plate-color scan, user confirmation, no food naming/calories) on-device meal-photo support.
- **F-030** (batch 2 in-session slice; Tester done; persistence/timing deferred) per-exercise and session pause/stop across timed kinds (no nutrition timer).
- **F-031** (owner-approved protocol v2 2027-01-01; Tester PASS at `dba899e`; published in v1.3.0 production release (2027-01-01)) shared exercise/machine dual mode: consent-gated host queue (canonical exercise + optional equipment; cap 20), per-person active-item completed-set count and latest reps/load/RPE, existing summary/cheers, explicit both-phone consent before data, protocol v2-only, immediate revoke/stop sharing, no persistence/cloud/merged logs. D-70; paired-emulator UAT and 974 integrated tests. Equipment-aware per-item counts remain unavailable in local set rows.
- **F-032** (owner-approved 2027-01-01; Tester PASS; published in v1.3.0 production release (2027-01-01)) real-boot quote loading view: deterministic local approved quote/attribution/license/gate copy while the profile gate loads, honest loading/empty/error fallbacks, reduced motion, no fake delay and no quote gating of profile resolution. Pre-`runApp` seeding remains outside the view; B-012 cold-start measurement remains open.
- **F-033** (first batch; Tester done) first-run guided tutorial with replay.
- **F-034** (owner-approved fields 2027-01-01; Tester PASS; published in v1.3.0 production release (2027-01-01)) preferences-only read-only formula reference: D-64 fields and current D-07/D-50/cardio/M-WRK-04/muscle/F-028/streak/quote-index rules sourced from live domain helpers; no edit controls, raw dumps, debug/cheat actions, or schema/network changes. English-only page copy; localization/legal copy gates remain.
- **F-035** (audited/done for approved batches; [CROSS_MODULE_CONSISTENCY.md](../CROSS_MODULE_CONSISTENCY.md) + static guards; deferred features excluded) cross-module consistency matrix.

See [PHASE8_PLAN.md](../PHASE8_PLAN.md) for risks, gates, and the full owner decision list.
- **F-036** (owner-approved 2027-01-01; Tester PASS; merged into `develop`; included in the published v1.3.0 production release (2027-01-01)) 3D raster avatar passes, idle WebP flipbook, body atlas, production exercise how-to illustrations, and exercise renders. The owner-approved T5 interactive-motion extension (six animation packages, loading/tutorial/feedback/scoreboard wiring, shared button feedback) is recorded under F-036 rather than a separate F-ID; see [PHASE9_3D_VISUAL_PASSES.md](../PHASE9_3D_VISUAL_PASSES.md), [PHASE11_T5_INTERACTION_ANIMATIONS.md](../PHASE11_T5_INTERACTION_ANIMATIONS.md), and [PHASE10_BUNDLE_EVIDENCE.md](../PHASE10_BUNDLE_EVIDENCE.md). Post-v1.3.0 owner follow-up (D-72): shared muscle body maps reverted to the accepted 2D SVG baseline across the app; 3D body-atlas app assets removed from packaging (masters archived); 3D avatar and exercise-technique passes unchanged; see [PHASE13_BODY_MAP_2D_REVERT.md](../PHASE13_BODY_MAP_2D_REVERT.md). Post-v1.3.0 T6 (D-73/D-74): silent app-open launch reveal, three ambient parallax layers, loading-card shimmer, tab mist wipe, and 9-file offline interaction sound library with manifest rules are **shipped in the v1.4.0 production release** (2027-01-01) and smoothed by the v1.4.1 animation flicker/prefetch hotfix; see [PHASE14_T6_MOTION_SOUND.md](../PHASE14_T6_MOTION_SOUND.md) and [PHASE15_V1_4_0_RELEASE_EVIDENCE.md](../PHASE15_V1_4_0_RELEASE_EVIDENCE.md).
