# Phase 1 Approver Checkpoint — Signed Off 2026-12-30

**Status:** **Signed off on 2026-12-30 (America/Mexico_City).** Phase 2 is authorized. This
checkpoint records the Approver's acceptance of the P1.9 schema v2 migration and the full P1.12
wiki dataset via the instruction **"merge and continue"**. It does not close the outstanding P1.6,
P1.8, or P2.12 gates, authorize production data seeding, or create a stable production release.

**Feature:** F-017 (Phase 1 checkpoint)  
**Authority:** [PLAN.md](PLAN.md) is the source of truth; [EXECUTION_ORDER.md](EXECUTION_ORDER.md)
step 23 is signed and step 24 records the initial Phase 2 dispatch.

---

## 1. Acceptance and merges

### 2026-12-30 acceptance merges

| Deliverable | Acceptance | Merge commit |
|---|---|---|
| P1.9 schema v2 migration (`sleep_logs.recovery_feeling`, goal metric/lifecycle fields) with v1 -> v2 migration test | Accepted 2026-12-30 by "merge and continue"; schema v2 is current | `3f3fce4` |
| P1.12 full EN/ES wiki dataset (muscle, exercise catalog, exercise wiki, terms/hotlink registry) | Accepted 2026-12-30 by "merge and continue" | `9d3a18d` |
| P1.9/P1.12 acceptance labels in the review UI | Accepted-state labels merged | `ec72f17` |
| P1.12 dataset acceptance states (approved claims; citations remain reviewed) | Review states updated without changing evidence grades/caveats | `f6f2c89` |

### Previously accepted Phase 1 deliverables

- P1.0 scaffold and P1.1–P1.3 design foundation merged to `develop`; the Fivefold Garden review
  build is included.
- P1.6 CI/PR template and P1.11 Exercise Wiki/taxonomy v1.0 contract merged to `develop`.
- P1.13 visual system merged as `5fe0063`.
- D-40–D-43 exercise-detail extension merged as `725938e`.
- D-44–D-46 how-to/monkey/economy follow-up merged as `cc1ae30` (release `review-66aa35d`).
- P1.10 analytics contract merged as `ed980e7` (review `review-78a99fc`); D-47 confirmed.
- P1.4 Drift schema merged as `cd47a5d` (release `review-5a69780`); D-48 confirmed.
- P1.8 quote library merged as `70959af` (release `review-c8a1305`); D-49 confirmed.
- P1.5 repository interfaces, P1.7 aggregate baseline report, and P1.9 D-06/D-08 decisions merged
  as `cc4f519` (release `review-97a4d6d`); D-06/D-08 confirmed.

The acceptance UI labels and P1.12 dataset acceptance states are merged into `develop`
(`ec72f17`, `f6f2c89`), but **no new signed review build has been published for them**.

---

## 2. P1.9 schema v2 and migration test

- **Schema v2 is current.** Schema v1 remains the frozen initial schema; the accepted P1.9
  migration is an explicit `onUpgrade` step from v1 to v2 that rebuilds only `sleep_logs` and
  `goals`. Both schemas preserve **34 tables, 27 indexes, and 2 append-only ledger triggers**.
- The migration adds `sleep_logs.recovery_feeling` (1–5 when present), constrains
  `recovery_score` to 0–100, and adds `goals.metric_key`, `recurrence`, `status`, and
  `completed_at`, with the `active`/`status` mirror check. Existing rows are preserved; migrated
  nights keep `recovery_feeling` NULL; invalid legacy recovery caches clear to NULL; inactive v1
  goals become archived. Unregistered transitions fail fast.
- **Migration test:** `test/database_migration_test.dart` instantiates a real v1 database from the
  tracked v1 snapshot, inserts synthetic v1 rows, and runs Drift's `SchemaVerifier.migrateAndValidate`
  to v2. It asserts the v2 snapshot, data survival, defaults/legacy mapping, new checks, preserved
  ledger triggers, and append-only update rejection. `test/app_database_test.dart` covers schema
  v2, constraints, and fail-fast transitions. Both snapshots are tracked:
  `test/drift_schemas/zen_monkey_v1.json` and `zen_monkey_v2.json`.
- P1.5 `SleepRepository`, `GoalRepository`, and analytics source contracts are aligned to the v2
  fields. D-06/D-08 are confirmed; production recovery/goals domain and repository
  implementations remain P2 work.

---

## 3. P1.12 dataset counts and honest evidence caveats

Accepted dataset: `assets/data/muscle_wiki.json`, `exercise_catalog.json`,
`exercise_wiki.json`, and `wiki_terms.json`.

| Scope item | Count |
|---|---:|
| Reference exercises | 897 |
| Canonical muscle groups | 24 |
| Canonical muscle/region entries | 63 (61 muscle + 2 tendon) |
| Terms | 120 |
| Equipment families / subtypes | 7 / 7; 66 / 66 |
| Hotlink-enabled aliases | 359 of 938 (579 search-only) |
| Null-equipment source rows resolved | 137 / 137 |
| Unassociated regions / groups preserved without fabricated mappings | 3 regions / 2 groups |

**Review states:** approved for **174 muscle claims, 2,691 exercise claims, and 120 term claims**.
**Citations remain `reviewed`:** 104 muscle, 106 exercise (64 journal + 40 institutional + 2
`reference_work`), and 0 term. The acceptance did not change evidence grades or caveats.

**Evidence honesty:**

- Muscle claims remain **96 E2, 54 E3, 24 E4**; there are **no E1 claims**.
- All exercise claims (2,691) and all term claims (120) remain **E4**; no E1–E3 exercise/term
  claims were fabricated. Term definitions are project vocabulary and have no external citations.
- Exercise citations are direct reference works only for the E4 claims; reference works do not
  satisfy D-23's journal + institutional evidence standard. The 2,691 exercise claims and 120
  term claims must not be presented as E1–E3 evidence.
- Citation verification is at metadata/URL/abstract-or-outline level, not full-text line-by-line
  review. Muscle claim caveats and the E4 caveat remain recorded.
- Spanish prose and aliases are machine-assisted and remain a localization caveat; this
  acceptance does not assert native-Spanish review.
- 28 `other` movement patterns and 37 medium-confidence equipment/classification calls remain
  flagged for later content review.
- The datasets are **not seeded** into production tables; P2.12 runtime search/hotlink UI and
  production seeding remain pending.

---

## 4. Accepted review build chain

The latest signed review build at the time of this checkpoint is **`review-0104c92`** (the prior
P1.9-migration/P1.12 review candidate). The next signed review build is **pending publication**;
the acceptance labels and dataset states merged in `ec72f17`/`f6f2c89` are not yet represented by
a new signed build, and no new accepted build is claimed here.

Signed review builds referenced by the accepted chain include:

- `review-5e51197` — P1.13 visual system (merged `5fe0063`).
- `review-74c24c9` — exercise-detail prototype (merged `725938e`).
- `review-66aa35d` — how-to/monkey/economy follow-up (merged `cc1ae30`).
- `review-78a99fc` — P1.10 analytics contract (merged `ed980e7`).
- `review-5a69780` — P1.4 schema (merged `cd47a5d`).
- `review-c8a1305` — P1.8 quote library (merged `70959af`).
- `review-97a4d6d` — P1.5/P1.7/P1.9 review line (merged `cc4f519`).
- `review-0104c92` — latest signed review build (prior review candidate; P1.9 schema v2 migration
  and P1.12 review line).

---

## 5. Outstanding gates (not closed by this checkpoint)

- **P1.6 remote branch protection:** CI and the PR template are merged, but GitHub `main`/`develop`
  branch protection still needs a repository administrator. Do not mark P1.6 fully complete until
  that remote evidence exists.
- **P1.8 quote legal/credit and Spanish localization:** the 62-quote library is accepted, but
  Perseus/Wikisource/Latin Library legal/credit review and Spanish localization review remain
  gates before F-006/commercial use. The quote library is not wired into F-006/P2.6 and the
  `quotes` table is not seeded.
- **P2.12 runtime and seeding:** P1.12 content is accepted, but runtime wiki sheets, curated
  hotlinks/search UI, production seeding, and runtime/UI verification remain pending. No
  production data is seeded.
- **Related, also not waived:** the exact 63-region visual-ID mapping remains pending; production
  F-ID reconciliation for the D-40–D-46 review extensions and P2.6 quote wiring/seeding remain
  separate.

**No production data seeding and no stable production release.** The production entrypoint
remains the Phase 1 scaffold; no `v*` production tag or stable release exists.

---

## 6. Phase 2 authorization and initial Wave A dispatch

**Phase 2 is authorized as of 2026-12-30.** The initial Wave A dispatch is recorded in
[EXECUTION_ORDER.md](EXECUTION_ORDER.md) step 24 as:

- **P2.0** — `feature/profile-onboarding` (F-012: app shell, navigation, onboarding, local
  profile/settings/targets).
- **P2.10** — `feature/analytics-engine` (F-015: deterministic local analytics engine and tests).
- **P2.1–P2.3** — Wave A follow-ups **after the shell baseline**: `feature/workout-module`
  (P2.1/F-002), `feature/nutrition-module` (P2.2/F-003), and `feature/sleep-water` (P2.3/F-004 +
  F-011).

**Branch rule:** every Phase 2 branch starts from `develop` and **remains unmerged until the Phase
3 checkpoint**, including the initial P2.0/P2.10 dispatch. The Tester may use a throwaway
`test/integration-phase-2` branch for combined test runs; it is not `develop`. P2.9/F-014 remains
deferred by D-09; F-014 runtime import is inactive. No production seeding or stable release is
authorized by this checkpoint.

---

## 7. Non-claims

- No new signed review build is claimed beyond `review-0104c92`; the next signed review build is
  pending publication.
- Acceptance promotes dataset review states; it does not change evidence grades, citation counts,
  or caveats, and it does not prove native-Spanish or separate clinical review.
- No P1.6 remote branch protection, P1.8 legal/credit or Spanish localization, P2.12 runtime
  search/hotlink UI, or production seeding is claimed complete.
- No production data is seeded and no stable production release has been cut.
- This checkpoint documentation changes no code, data JSON, schema, tests, or review UI.
