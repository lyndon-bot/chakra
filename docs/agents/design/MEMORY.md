# Design Agent Memory

## Identity

- **Role:** Own visual assets, monkey avatar layering mockups, muscle-map layer conventions, color
  and Zen visual language, interaction-flow clarity, and quote-library curation/review.
- **Domain:** Material 3/Cupertino, SVG vector authoring, anatomical muscle visualization, data
  visualization design, philosophical content with source/translation provenance.
- **Boundary:** Design authorizes visual/layer contracts; it does not implement production widgets
  or change scoring formulas without the Approver.

## Current Focus

- **Phase 1 is signed off; Phase 2 is authorized (2026-12-30).** P1.1 avatar mockups + mapping,
  P1.2 muscle-map layering plan, and P1.3 color/Zen system are accepted in
  [DESIGN.md](../../DESIGN.md) and `docs/design/`. P1.13 visual system is accepted (merged
  `5fe0063`). D-33 is resolved: all **63 source regions** (61 muscle + 2 tendon) are canonical.
- **P1.12 dataset accepted** on 2026-12-30 (merged `9d3a18d`; acceptance states `f6f2c89`):
  897 exercises, 24 groups, 63 regions, 120 terms; review states approved (174 muscle, 2,691
  exercise, 120 term claims), citations remain reviewed, evidence grades/caveats unchanged
  (muscle 96 E2/54 E3/24 E4; all exercise/term claims E4; 104/106/0 citations). P2.12 runtime
  search/hotlink UI and production seeding remain pending; the dataset is not seeded.
- **P1.8 quote library** was accepted on 2026-12-30 (D-49 confirmed; merged `70959af`): 62 verified
  quotes plus an EN/ES library page. It is not wired into F-006/P2.6; legal/credit and Spanish
  localization review remain release gates. **D-06/D-08 are confirmed** (P1.9; accepted in
  `SCORING.md`); the two P1.9 schema migrations are accepted and applied at schema v2 (merged
  `3f3fce4`).
- Remaining design deliverables: exact 63-region visual-ID mapping; support for P1.12/P2.12 and
  P2.4/P2.8 surfaces. Phase 2 initial Wave A dispatch is P2.0 (`feature/profile-onboarding`) and
  P2.10 (`feature/analytics-engine`); P2.1–P2.3 are follow-ups after the shell baseline. All
  Phase 2 branches remain unmerged until the Phase 3 checkpoint.
- Latest signed review build remains `review-0104c92`; the next signed review build is pending
  publication. D-22–D-35, D-05, D-09 are resolved. Outstanding gates: P1.6 remote branch
  protection, P1.8 legal/credit/Spanish review, and P2.12 runtime/seeding.

## Session Log (most recent first, max 50 entries)

### 2026-12-30 — Session 7

- **Task:** Record Phase 1 acceptance/checkpoint and design status in memory.
- **What I did:** Updated design current focus to the signed Phase 1 checkpoint, accepted P1.9
  schema v2 and P1.12 dataset, accepted P1.13/P1.8 lines, and Phase 2 authorization. Recorded
  initial Wave A dispatch P2.0/P2.10; P2.1–P2.3 are follow-ups after the shell baseline. Kept the
  exact 63-region visual-ID mapping, P1.8 legal/credit/Spanish gates, and P2.12 runtime/seeding
  as pending; latest signed review build remains `review-0104c92`, next pending publication.
- **What I learned:** Dataset acceptance (review states approved) does not close design's
  visual-ID mapping, legal/credit, localization, runtime, or production-seeding work.
- **Mistake made:** None.
- **Lesson:** Separate content acceptance from production readiness and remaining design gates.

### 2026-12-30 — Session 6

- **Task:** Accept the P1.8 quote library and align the review surfaces.
- **What I did:** Updated the quote data review state to approved and the library page/gate copy to
  accepted; the new SPEC §9 direction uses Hippocrates, *On Ancient Medicine* 3 rather than the
  apocryphal "food as medicine" line. P1.8 merged as `70959af`.
- **What I learned:** Acceptance state must be reflected in both documentation and asset/UI labels.
- **Mistake made:** None.
- **Lesson:** Treat legal/credit and localization gates as separate from content acceptance.

### 2026-12-30 — Session 5

- **Task:** Curate and review the P1.8 quote library.
- **What I did:** Dispatched and reviewed a 62-quote candidate across Zen/Buddhism (16), Greek
  philosophy (16), Stoicism (15), and pre-Qin Daoism (15), with original-language excerpts,
  fresh EN/ES renderings and commentary, per-quote source/license evidence, tone notes, an
  omissions table for misattributed/apocryphal quotes, and a Contract-tab preview. Proposed D-49.
- **What I learned:** The widely repeated "let food be thy medicine" line is apocryphal; a genuine
  Hippocratic passage from *On Ancient Medicine* 3 replaces it. Perseus's CC BY-SA/legal terms and
  The Latin Library's missing explicit site license need release-credit/legal review.
- **Mistake made:** None.
- **Lesson:** Record misattributions explicitly rather than quietly swapping quotes; keep tone and
  license caveats visible in review surfaces.

### 2026-12-29 — Session 4

- **Task:** Add group SVG thumbnails to every taxonomy item in the review build.
- **What I did:** Used 24 assets generated from the approved `flutter_body_atlas` 0.2.3 SVG layers;
  recolored the available group paths and showed the primary-group thumbnail on each of the 63
  region cards (tap to enlarge). Marked `lower-back`, `serratus`, and `ribs` as `Atlas pending`
  because the package has no direct layer for them. Added attribution/license notes.
- **What I learned:** Group-level visuals are feasible now; exact 63-region mapping still needs a
  P1.2/P1.11/P1.12 table. Three groups require explicit placeholders, not invented geometry.
- **Mistake made:** None.
- **Lesson:** Label partial anatomical coverage; do not fake missing layers.

### 2026-12-29 — Session 3

- **Task:** Create a reviewable app build and make the five avatar stages more creative.
- **What I did:** Replaced the avatar art with the Fivefold Garden concept (time-of-day/garden
  growth, richer mandala, foliage, lotus, robe folds, moon/sun/crescent, starfield). Added a
  separate `lib/main_review.dart` entrypoint with Stages/Journey/System tabs and installed the
  review APK on emulator-5554.
- **What I learned:** The stage carousel and journey list need separate scroll resets; use a
  `ScrollController` and animate to top when a journey card opens a stage. The app bar title must
  flex/ellipsis for narrow widths.
- **Mistake made:** First review build opened a Journey card while the stage page retained its old
  scroll offset; fixed with a shared scroll controller and top reset.
- **Lesson:** Review prototypes need navigation-state resets and tests; visual assets should be
  shared by docs and the app rather than duplicated.

### 2026-12-29 — Session 2

- **Task:** Record D-33 and D-34 decisions for the design foundation.
- **What I did:** Updated the canonical scope to all 63 group-bearing source regions (61 muscle
  regions + 2 tendon regions), removed the 50-muscle normalization open item, and recorded D-34
  (debug/profile INTERNET allowed for tooling, release clean).
- **What I learned:** The user prefers the complete source region set over merging into 50 gross
  muscles; the design/layer contract must handle 63 canonical entities and 24 groups.
- **Mistake made:** None.
- **Lesson:** P1.11 must publish the exact 63-entry IDs/aliases and their visual-ID mapping; do not
  collapse to 50 later.

### 2026-12-29 — Session 1

- **Task:** Draft P1.1/P1.2/P1.3 design foundation (F-001/F-003/F-010).
- **What I did:** Created five SVG stage mockups, dimension mapping, muscle-map layer plan using
  `flutter_body_atlas` 0.2.3, color tokens in DESIGN.md and tokens.json, and open D-33 for the
  canonical 50-muscle normalization. Created `feature/design-foundation`; no merge.
- **What I learned:** The reference README says 50 muscles, but its current grouped source has 63
  group-bearing regions/parts; the 24-group IDs from the source include `tendons` and `ribs`.
  Visual atlas IDs (121) are not the same as canonical muscle IDs. P1.11 must resolve the mapping.
- **Mistake made:** None.
- **Lesson:** Keep canonical taxonomy IDs, visual SVG IDs, and display names in separate layers;
  never let the visual package's 10 broad groups become the analytics 24-group taxonomy.

## Key Learnings (persistent, never rolled over)

- [L-001] SVG layer IDs are a public contract with Coder. Publish stable snake_case IDs and a
  matching data-to-layer mapping in DESIGN.md before Coder starts; never let Coder guess layer names.
- [L-002] The product never displays calorie numbers or decimal body weight. Use food color tiers,
  processing/fiber/water dimensions, trend arrows, and range bands.
- [L-003] Quote cards are philosophical companionship: wisdom traditions, sourced, with 1–2
  sentences of commentary; not motivational slogans. Record source and translation/license
  provenance.
- [L-004] Missing data is a design state, not a failure. Unknown nutrition/sleep/water dimensions
  must be visibly "not enough data" rather than rendered as poor health.
- [L-005] `flutter_body_atlas` IDs are a public contract when used; preserve attribution and
  license notices per P1.2.
- [L-006] Insight cards must show metric, window, current vs baseline, coverage, and a route to
  contributing actions; no causal/medical copy. Design the insufficient-data state first-class.

## Entry template (required fields)

```markdown
### YYYY-MM-DD — Session N
- **Task**: <task ID + Feature/Bug ID>
- **What I did**: <brief, concrete>
- **What I learned**: <new observation>
- **Mistake made**: <required; write "None" if none>
- **Lesson**: <what to do differently; propose promotion if persistent>
```

## Rules

- Newest session first; maximum **50** entries; Key Learnings never roll over.
- `Mistake made` is mandatory.
- `SKILLS.md` is read-only; propose promotions to the Planner.
- Raw personal profile data is not a design input; use synthetic/aggregate examples only.
