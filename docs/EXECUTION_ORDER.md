# Router Execution Order — Zen Monkey v1.0

**Queue version:** 4.4 (2026-12-31; Zen Monkey v1.0.0, v1.0.1, v1.0.2, and v1.1.0 stable releases published; Phase 5 hardening, Phase 6 expansion, and Phase 7 follow-up released)

**Authority:** [PLAN.md](PLAN.md) is the source of truth; this file is the numbered queue the Router feeds
to Workers. If the two disagree, stop and fix PLAN.md first.  
**Historical state at Phase 2 authorization (superseded by the 2026-12-30 update below):** P0.8 complete; Phase 0 execution is **authorized** and P0.1–P0.7 are complete, with the Phase 0 Approver checkpoint (step 10) **signed off on 2026-12-29**. D-05–D-09 and D-13–D-49 are resolved; F-011–F-019 are approved. **The Phase 1 Approver checkpoint (step 23) was signed off on 2026-12-30.** On that date the Approver accepted the P1.9 schema v2 migration and the full P1.12 wiki dataset by instructing "merge and continue": P1.9 migration merged as `3f3fce4`, P1.12 dataset as `9d3a18d`, acceptance UI as `ec72f17`, and dataset acceptance states as `f6f2c89`. Schema v2 is current. P1.12 review states are approved (174 muscle claims, 2,691 exercise claims, 120 term claims); citations remain `reviewed`; evidence grades/caveats are unchanged (muscle E2/E3/E4 = 96/54/24; all exercise/term claims E4; 104 muscle / 106 exercise / 0 term citations). Accepted Phase 1 lines: P1.0 scaffold, P1.1–P1.3 design, P1.4 schema (`cd47a5d`, release `review-5a69780`), P1.5 interfaces/P1.7 report/P1.9 decisions (`cc4f519`, release `review-97a4d6d`), P1.6 CI/PR template, P1.11 contract, P1.8 quotes (`70959af`, release `review-c8a1305`), P1.10 contract (`ed980e7`), P1.13 visual system (`5fe0063`), exercise-detail extension (`725938e`), and how-to/monkey/economy follow-up (`cc1ae30`, `review-66aa35d`). **Phase 2 is authorized.** Initial Wave A dispatch is **P2.0** (`feature/profile-onboarding`) and **P2.10** (`feature/analytics-engine`); **P2.1–P2.3** are Wave A follow-ups after the shell baseline. All Phase 2 branches start from `develop` and remain unmerged until the Phase 3 checkpoint. The latest signed review build is `review-0104c92` (prior review candidate); the next signed review build is pending publication. Outstanding gates: P1.6 remote `main`/`develop` branch protection still needs a GitHub admin; P1.8 quote legal/credit and Spanish localization review remain before F-006/commercial use; P2.12 runtime search/hotlink UI and production seeding remain pending. No production data is seeded and no stable production release exists. The `review/phase1-ci-wiki` line carries the D-35 review-only local account/profile preview with local JSON import (D-38); D-39 approves the mapped JSON as the public bundled starter. D-36/D-37 keep review pre-releases unstable and stable production releases on `v*` tags from `main`. F-014 remains inactive; the raw PDF and imported profiles stay local-only.

**Current state update (2026-12-30):** Phase 2 is implemented and merged (P2.0–P2.15, including
D-50 owner import and P2.15 image search). Phase 3 evidence is merged; the Approver accepted the
P3.6 checkpoint with “looks good proceed” and directed Phase 4 to proceed. Published review build:
`review-8b6e842`. The Approver reported B-008 on the emulator (Training → Library header consumed
the viewport; exercise cards hidden); fix `c532f5a` makes the whole library browser one scroll
view, adds a short-viewport regression test, passes `fvm flutter analyze` and **622 tests**, and
was installed in place on `emulator-5554` with review signing while preserving the owner's 103
workout logs/238 set logs/2,065 coins and purged usage events. **Phase 4 is complete:** the
production build was audited (75.5 MB, zero `INTERNET`, production certificate, no private data),
`develop` was merged to `main` at `adef190`, tag `v1.0.0` was pushed, and production run
`52903572499` succeeded. Stable release:
<https://github.com/lyndon-bot/chakra/releases/tag/v1.0.0>; evidence in
[PHASE4_RELEASE_EVIDENCE.md](PHASE4_RELEASE_EVIDENCE.md). D-51 records the owner's choice to keep
the journal local: the private journal remains out of public Git/APKs, the local emulator data is
preserved across same-signing updates, and the private file is re-imported after a signing/device
change. Outstanding gates: P1.6 remote branch protection, P1.8 legal/credit/Spanish, production
wiki-table seeding, and 63-region visual-ID mapping.

**Current state update (2026-12-31):** Stable **v1.0.1** was published from `main` commit
`7447c5c` by production run `53012496776`:
<https://github.com/lyndon-bot/chakra/releases/tag/v1.0.1>. It addresses B-009, the owner-import
crash reported on the Approver's Pixel 8 after selecting the journal JSON, by replacing the locked
`file_selector` path with `file_picker` 13.6.3 and adding pre-read JSON/size guards. Local checks:
analyzer clean, 623 tests, owner preview on API 34 and API 36, official v1.0.1 installed in place
on `emulator-5554` with the owner's 103 practice sessions / 2,060 coins preserved. The Approver
chose "Keep it local" for the private journal (D-51); public artifacts remain data-free and
zero-`INTERNET`. Phase 5 post-release hardening is underway under
[PHASE5_PLAN.md](PHASE5_PLAN.md) with evidence in [PHASE5_EVIDENCE.md](PHASE5_EVIDENCE.md); no
v1.1.0 tag is authorized. Outstanding gates remain P1.6 remote branch protection, P1.8
legal/credit/native-Spanish, production wiki-table seeding, and 63-region visual-ID mapping.

**Current state update (2026-12-31, later):** Stable **v1.0.2** was published from `main` merge
`5d661b8` (feature commit `0cdbcb2`) by production run `53025938682`:
<https://github.com/lyndon-bot/chakra/releases/tag/v1.0.2>. The owner confirmed v1.0.1 import works (B-009 closed) and then
directed that imported exercises show their journal muscle groups, match every exercise, and be
remappable in the app (D-52). v1.0.2 adds schema v3 `owner_import_entries`, captures source
muscle groups, maps **957/957** owner exercise entries (37 canonical, 665 normalized, 255
similarity-labelled, 0 unresolved), and adds Remap in session detail plus Training -> Log ->
Exercise mappings. Local checks: analyzer clean, 629 tests; emulator re-import showed 103 sessions,
2,545 sets rebuilt, 103 rewards already recorded, 2,060 coins preserved. Release asset
75,867,624 bytes, SHA-256 `3a0cd47…e0535a`, zero `INTERNET`, production certificate, checksum
verified. Owner phone confirmation for v1.0.2 is still pending; B-010 remains open. **P5.1 API 36**
was completed for the 1.1.0+4 candidate on 2026-12-31 (clean AVD, full owner import, core tabs, no
app crash; see [PHASE5_EVIDENCE.md](PHASE5_EVIDENCE.md) §3). **P5.2 wiki-table seeding** is done on
the 1.1.0+5 candidate (2026-12-31; carried into 1.1.0+7): accepted counts are seeded idempotently at startup (2,985
claims, 106 citations, 4,115 direct links, 120 terms, 748 table-storable aliases, 12,402
localized rows), with the asset-backed search retained; see [PHASE5_EVIDENCE.md](PHASE5_EVIDENCE.md)
§4. P5.3's proposed mapping and P5.4 credits are implemented; design/legal/native reviews and
P5.6 release approval remain.

**Current state update (2026-12-31, Phase 6 + P5.4 candidate):** The owner directed the Phase 6
expansion recorded in D-53–D-59: imported sessions count in workout analytics; schema v4 body
composition (weight/body-fat %/self-rated density/derived lean mass); cardio points and
visualizations; exercise video hand-off and positional guidance; paired-phone Bluetooth shared
workout; encouragement, motion, and app icon. P5.2 then added idempotent production seeding of
the accepted wiki tables. The production-signed local candidate is **1.1.0+7** (not tagged, not
merged to `main`, not published). Automated evidence: analyzer clean, **655 tests passed**;
candidate APK audit (79,355,217 bytes, SHA-256 `49fe2759…4faee7f`, production certificate, zero
`INTERNET`, same Bluetooth legacy/scan/connect plus capped legacy location permissions;
advertising removed) passed. On `emulator-5554`, +7 installed in place, preserved 103 logs /
2,545 sets / 957 owner entries / 2,060 coins, and kept 2,985 wiki claims / 106 citations /
4,115 direct links / 120 terms / 748 aliases / 12,402 localized rows; Profile → Sources &
licenses showed the required credits, switched to Spanish, and opened the bundled notices and
package-license page. 1.1.0+6 was the last build installed on both emulators and verified the
Bluetooth room end-to-end (host/guest, both monkey cards, cheer delivery, live session sync
`Strength · 1/1 sets`). P5.1 API 36 full smoke passed on 1.1.0+4. A physical two-phone check
remains recommended; no v1.1.0 release is authorized. P5.3's proposed 63-region body-atlas map
(28 mapped / 35 explicitly unresolved, Design review pending) is included in +7 as data-only
and not wired to runtime highlighting; P5.4 credits are in +7, while legal/native-Spanish
review, mapping review/wiring, and release approval remain. See [PHASE6_PLAN.md](PHASE6_PLAN.md),
[PHASE6_EVIDENCE.md](PHASE6_EVIDENCE.md), [PHASE5_EVIDENCE.md](PHASE5_EVIDENCE.md), and the
[P5.6 release decision packet](P56_RELEASE_DECISION.md).

**Current state update (2026-12-31, Phase 7 release published):** The owner directed Phase 7
(offline workout-image sharing for WhatsApp, interactive muscle-group coverage image, broader
image/number/chart motion, and a seeded data-driven monkey appearance that evolves with practice,
activity, streak, levels, and stage) and explicitly approved **Production v1.1.0 on GitHub** with
**image + caption via the Android share sheet** (no link-preview web host/embeds). Candidate
**1.1.0+11** passed analyzer clean and **668 tests**, production-signed APK audit (79,936,270 bytes,
zero `INTERNET`, no private data), and API 34 verification (owner data preserved: 103 logs /
2,545 sets / 957 owner entries / 2,060 coins; share chooser image+caption opened; generated
1080×1920 PNG; coverage selection and seeded appearance reviewed). It was committed as
`e5801c2`, merged to `main`, tagged **`v1.1.0`**, and published by production workflow run
`53061486010` on 2026-12-31 (2027-01-01 UTC):
<https://github.com/lyndon-bot/chakra/releases/tag/v1.1.0>. Published APK:
79,936,270 bytes, SHA-256 `1d850a6755040d121ca343b627b9dbf33b74d362462465ea88d95243fb1f2ed3`;
downloaded artifact audited and installed over API 34 owner data. CI for `develop`/`main` on the
release commit succeeded. See [PHASE7_EVIDENCE.md](PHASE7_EVIDENCE.md) and
[PHASE7_PLAN.md](PHASE7_PLAN.md). Known follow-ups remain B-010/B-011/B-012 device confirmations,
P5.3 design review/wiring, full legal/native-Spanish review, and P1.6 branch protection; the
owner's release approval did not waive them.

**Review handoff gate (P-017):** Before asking the Approver to review any gate, branch, or task,
install and leave open a current review build on the emulator (`emulator-5554`), and state the
branch/commit, build, and screen/tab to inspect. A docs-only review still needs an in-app review
view; do not ask for review from an old build or without one. Also include the GitHub Release URL
for the same commit (P-018); push the `review/**` branch to trigger the unstable review pre-release workflow. Stable production release handoffs require a `v*` tag on `main` and the production key (D-37).

The Router must verify that a task's dependencies are marked done and the relevant gate is signed
before dispatching it. Each dispatch includes its `F-###`/`B-###`, deliverables, verification
commands, and return format.

---

## A. Phase 0 — Environment Gate

> Do not dispatch P0.1 until the Approver gives the separate execution go-ahead. Do not run
> `wsl --shutdown` inside the WSL agent session at any point.

| Step | Dispatch | Owner | Precondition | Exit evidence |
|---:|---|---|---|---|
| **0** | Confirm D-01/D-02 defaults or overrides; commit/agree the planning docs | Planner + Approver | Plan handed off; execution go-ahead exists | Decision record; git state clean enough to survive HOST-1 |
| **1** | **P0.1** — stage `.wslconfig` with `nestedVirtualization=true` | Infra (prepare) + Approver (Windows edit) | Step 0 | Windows `.wslconfig` content verified; **do not restart yet** |
| **2** | **P0.2a** — install base packages/QEMU/runtime libs; add user to `kvm` | Infra | Step 1 staged | apt success; `id -nG` not yet expected to show `kvm` until HOST-1 |
| **3** | **HOST-1** — `wsl --shutdown` from Windows PowerShell, reopen Ubuntu, reconnect Harness | Approver (host) | Steps 1–2 complete and work saved | Session reconnects; this is a planned hard stop, not a failure |
| **4** | **P0.2b** — verify `kvm` membership and `/dev/kvm` read/write | Infra | Step 3 | `id -nG` includes `kvm`; KVM r/w. **FAIL-FAST GATE.** If failed, escalate; do not proceed to P0.3 |
| **5** | **P0.3** — install JDK 17 and Android SDK packages (platform 36, build-tools 35.0.0, emulator, API 34 image); verify acceleration | Infra | Step 4 | `java -version` 17.x; installed package list; `emulator -accel-check` reports KVM usable. If acceleration fails, escalate before AVD boot |
| **6** | **P0.4** — install FVM 4.4.1 and Flutter 3.41.9; configure SDK/JDK | Infra | Step 5 | `fvm --version`; `fvm list`; `fvm spawn 3.41.9 doctor -v` shows required ✓ checks |
| **7** | **P0.5** — install Dart/Flutter extensions on WSL remote; verify FVM SDK path | Infra | Step 6 | `Flutter: Run Flutter Doctor` succeeds from WSL; extension host is WSL: Ubuntu |
| **8** | **P0.6** — create and boot `Pixel_8_API_34` | Infra | Steps 4, 5 | `adb devices` shows device; `sys.boot_completed=1`; log path recorded |
| **9** | **P0.7** — scratch smoke app; launch and hot reload | Coder | Steps 6, 7, 8 | Launch + hot reload evidence; scratch project outside repo |
| **10** | **Phase 0 Approver checkpoint** — review P0.1–P0.7 + P0.8 | Approver | Step 9 | **Signed off 2026-12-29**; Phase 1 authorized |

**Stop after step 10.** Do not dispatch Phase 1 until the Approver signs.

---

## B. Phase 1 — Design, Data, and Scaffold

> Phase 1 reviewed branches may merge to `develop` incrementally. **The Phase 1 Approver
> checkpoint (step 23) was signed off on 2026-12-30; Phase 2 is authorized.** The Approver resolved
> D-02/D-03 before P1.0; D-24 and D-31–D-34 are confirmed. The exercise scope is all 897 exercises
> + 24 groups/63 source-derived regions (61 muscle regions + 2 tendon regions), EN/ES.

| Step | Dispatch | Owner | Precondition | Exit evidence |
|---:|---|---|---|---|
| **11** | Create `develop` from `main`; confirm D-02/D-03; dispatch **P1.0**, **P1.1**, **P1.2**, **P1.3** in parallel | Approver + Infra/Design | Step 10 signed | Scaffold branch + three design deliverables started |
| **12** | **P1.6** — GitHub branch/PR/CI configuration | Infra | P1.0 accepted | `develop` protection, PR template, CI using Flutter 3.41.9/JDK 17 |
| **13** | **P1.11** — finalize Exercise Science Wiki/taxonomy/evidence contract: equipment, body areas, classes, block formats, veracity rubric, citations, localization and hotlink terms | Exercise Scientist | P1.2; D-22/D-23/D-25–D-30, D-33 resolved | [EXERCISE_WIKI.md](EXERCISE_WIKI.md) v1.0 approved; schema delta explicit |
| **14** | **P1.12** — populate full EN/ES wiki dataset for all 897 exercises, 24 groups, 63 source-derived regions with summaries, names, equipment variants, evidence grades, verified citations | Exercise Scientist + Design | P1.11; D-31–D-33 resolved | Complete local dataset; completeness/review report; no raw personal data |
| **15** | **P1.13** — design the color+label+icon system for equipment/class/body area/block/evidence, wiki cards, and hotlinks | Design | P1.3, P1.11 | `docs/DESIGN.md` addendum; accessibility/contrast/color-blind checks; food/avatar conflict review |
| **16** | **P1.10** — finalize analytics contract: metrics, local-UI-event model, windows/baselines/coverage, insight object, canonical taxonomy consumption | Data Analyst | P1.11; D-24 resolved | [ANALYTICS.md](ANALYTICS.md) v1.0 approved; schema delta explicit |
| **17** | **P1.4** — Drift schema/migrations (consumes P1.10/P1.11, including D-21 fields) | Infra | P1.0, P1.10, P1.11; D-21 confirmed | `docs/SCHEMA.md`; schema/tests compile; analytics fields, exercise-wiki/evidence/terms, workout blocks/sets/load, usage events present |
| **18** | **P1.5** — repository interfaces (analytics, usage events, exercise wiki, workout blocks) | Infra | P1.4, P1.10, P1.11 | Interfaces compile; align with SCHEMA/DESIGN/ANALYTICS/EXERCISE_WIKI |
| **19** | **P1.7** — profile analysis spike (normalization + baseline trend report, local only) | Data Analyst with Design review | P1.2, P1.4, P1.11; D-09 input where available | Aggregate-only baseline trend report with provenance/confidence; no runtime seed/import; no raw data in Git |
| **20** | **P1.8** — 50–80 quote library + commentary | Design | P1.3 | `QUOTES` deliverable with source/license/commentary; tone review ready |
| **21** | **P1.9** — scoring/avatar/economy/goal decision closure | Design + Infra + Data Analyst consult + Approver | P1.1, P1.3, P1.7, P1.10, P1.11 | D-06–D-08 closed in PLAN decision log; formulas and invariants recorded |
| **22** | Record F-011–F-019 feature approval and F-014 deferral (D-09); update task IDs | Planner | Steps 12–21 | FEATURES/task IDs aligned to F IDs; F-014 inactive |
| **23** | **Phase 1 Approver checkpoint** | Approver | Steps 12–22 complete | **Signed off 2026-12-30**; Phase 2 authorized. P1.9 schema v2 + P1.12 dataset accepted; P1.6 remote protection, P1.8 legal/credit/Spanish, and P2.12 runtime/seeding remain outstanding gates |

**Step 23 signed 2026-12-30.** Phase 2 is authorized and proceeds under section C. Phase 2 tasks
without a valid F-ID or closed D-decision must not be dispatched.

---

## C. Phase 2 — Core Implementation

> Every Phase 2 branch starts from `develop` and remains unmerged until the Phase 3 checkpoint —
> including the initial Wave A dispatch **P2.0** (`feature/profile-onboarding`) and **P2.10**
> (`feature/analytics-engine`). **P2.1–P2.3** are Wave A follow-ups after the shell baseline.
> If a feature proposal is rejected, remove its task from the queue rather than leaving placeholder
> code. No production code may reference `PF-###`.

| Step | Wave | Dispatch | Owner | Precondition |
|---:|---|---|---|---|
| **24** | A | **P2.0** profile/onboarding/settings (`feature/profile-onboarding`) and **P2.10** analytics engine (`feature/analytics-engine`) as the initial Wave A dispatch; **P2.1–P2.3** (workout, nutrition, sleep + water) are Wave A follow-ups after the shell baseline | Coder + Data Analyst | Step 23 signed 2026-12-30; F-IDs approved; P1.5/P1.9/P1.10/P1.11 contracts available |
| **25** | B | **P2.4** avatar; **P2.5** economy/scoreboard; **P2.6** milestones/quotes; **P2.7** charts | Coder | Step 23 signed; Wave A contracts stable (interface-level, not merge-dependent) |
| **26** | C | **P2.8** goals/progress; **P2.11** insight cards; **P2.12** exercise wiki/hotlinks/classification UI; **P2.13** workout blocks/load logging | Coder | Step 23 signed; F-IDs approved; P2.11 needs P2.7/P2.10; P2.12 needs P1.12/P1.13/P2.1; P2.13 needs P1.4/P1.11/P2.1; P2.9/F-014 is deferred |
| **27** | — | Confirm every Phase 2 branch is in `review`, CI green, and no branch has merged to `develop` early | Planner | Steps 24–26; branch list, CI evidence, gate rule intact |

Waves are not a requirement to serialize commits; they are the Router's recommended grouping.
The Router may run tasks within a wave concurrently only when they do not require unapproved
shared-file changes.

---

## D. Phase 3 — Testing Gate

| Step | Dispatch | Owner | Precondition | Exit evidence |
|---:|---|---|---|---|
| **28** | Create throwaway `test/integration-phase-2` branch combining the Phase 2 branches (not `develop`); start **P3.0** test plan and **P3.1**, **P3.2**, **P3.3**, **P3.5** | Tester | Steps 24–26 branches available | Test branch exists; suites running, including analytics reconciliation, citation/wiki, color+label and workout-block checks |
| **29** | **P3.4** end-to-end airplane-mode test on the API 34 emulator, including insight journey, exercise-wiki citation/hotlink, color+label check, straight/superset/circuit plan, and local UI-event opt-in/disable/purge | Tester | Step 28 | E2E journey evidence |
| **30** | **P3.6** test report, analytics reconciliation, citation/veracity/wiki/hotlink/visual/workout-block evidence, and defect status | Tester | Steps 28–29 | Coverage ≥70% core logic; analytics totals reconciled; citations/wiki complete; test report; B-list status |
| **31** | **Phase 3 Approver checkpoint** | Approver | Step 30 | Signed report; no blocking bug; no Phase 2 PR merged early |

**Stop after step 31.** If any blocking defect remains, return the affected feature to Coder/Data
Analyst/Exercise Scientist and repeat the relevant tests. Do not merge to `develop`.

---

## E. Phase 4 — Integration and Release

| Step | Dispatch | Owner | Precondition | Exit evidence |
|---:|---|---|---|---|
| **32** | **P4.1** — merge Phase 2 branches into `develop`; rerun CI | Approver | Step 31 | `develop` clean; CI green — **done** (`92c1693`) |
| **33** | **P4.2** — release APK build (resolve D-04 signing first) | Coder | Step 32 | APK path, build log, version metadata — **done** (local 75.5 MB signed build; production workflow build succeeded) |
| **34** | **P4.3** — merged-manifest/APK + static network audit | Tester | Step 33 | Zero `android.permission.INTERNET`; no runtime network dependency — **done** (local + published APK, zero INTERNET, data-free, production certificate) |
| **35** | **P4.4** — merge `develop` to `main`; tag `v1.0.0` | Approver | Steps 33–34 | Release tag, final commit, artifact linked — **done** (`adef190`, tag `v1.0.0`, run `52903572499`, stable release URL) |
| **36** | Close the loop: update PROGRESS, final risk review, archive test evidence | Planner + Tester | Step 35 | Completion entry; no open blocking bugs — **in progress** (docs/release evidence update) |

---

## F. Router guardrails

1. Never skip a checkpoint because an agent says the code "looks good".
2. Never dispatch a task if its dependency is not marked done in
   [PROGRESS.md](agents/PROGRESS.md) or if its decision is still unresolved.
3. Never let a worker merge its own PR to `main` or `develop`; only the Approver merges protected
   branches.
4. Production code uses approved F-IDs; `PF-###` labels are historical proposal aliases. F-014/import is deferred by D-09.
5. On any surprise, first record a `B-###` and stop the dependent task. If the surprise changes the
   plan's assumptions, update PLAN.md/RISK.md and re-check the affected gate.
6. Keep raw profile data out of dispatch prompts, commits, PRs, CI logs, and test fixtures.
7. Do not dispatch analytics work until P1.10 and D-24 are closed. Every analytics return must
   identify metric, window, baseline, coverage, and explicit action/approved local-UI-event
   provenance; reject any result that implies causation, awards coins/milestones, uses network
   telemetry, or includes content/notes in UI events.
8. Do not dispatch P1.12 until D-31/D-32 are resolved; D-22–D-30 are confirmed. Every displayed
   exercise/muscle/equipment entity must have its names, taxonomy, labels and verified citations;
   colors must be paired with labels/icons; hotlinks must be curated and local. All 897 exercises,
   24 groups, 63 canonical muscle/region entries, and EN/ES content are required.
9. Exercise Scientist content/rubric authority is D-30; Coder UI ownership is not transferable
   without an explicit decision.
