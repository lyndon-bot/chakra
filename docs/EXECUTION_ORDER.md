# Router Execution Order — Zen Monkey v1.0

**Queue version:** 3.6 (2026-12-30; P1.4/P1.5/P1.7/P1.8/P1.9 accepted; D-06/D-08 confirmed; P1.9 migrations and P1.12 wiki dataset review candidates)

**Authority:** [PLAN.md](PLAN.md) is the source of truth; this file is the numbered queue the Router feeds
to Workers. If the two disagree, stop and fix PLAN.md first.  
**Current state:** P0.8 complete. Phase 0 execution is **authorized** and P0.1–P0.7 are complete; the Phase 0 Approver checkpoint (step 10) was **signed off on 2026-12-29**. Phase 1 is authorized. D-05, D-06, D-07, D-08, D-09, and D-13–D-49 are resolved. P1.0 scaffold and P1.1–P1.3 design foundation were accepted on 2026-12-29 and merged to `develop`; the Fivefold Garden review build is included. P1.6 CI/PR template and P1.11 contract are merged to `develop`; remote `main`/`develop` protection still needs a GitHub administrator. The P1.11 Exercise Wiki/taxonomy v1.0 contract is accepted and merged to `develop`; the P1.12 wiki dataset is a review candidate on `review/p1.12-wiki`. P1.13 visual-system tokens and preview were accepted on 2026-12-29 and merged to `develop` as `5fe0063`. The exercise-detail extension (D-40–D-43: 897 group maps, inferred early dates, training-load progress, saved effort tiers, hot swap) was accepted on 2026-12-29 and merged to `develop` as `725938e`. Production scope for that extension still needs F-ID reconciliation. The follow-up how-to/monkey/economy extension was accepted on 2026-12-30 and merged to `develop` as `cc1ae30` (review-66aa35d). It adds technique step-flow guides plus licensed RepDB illustrations, all-five monkey stage previews, and the final D-07 Zen Coin ledger with exercise-completion rewards. The P1.10 analytics contract was accepted on 2026-12-30 and merged to `develop` as `ed980e7`; D-47 is confirmed. The P1.12 wiki dataset is a review candidate (not approved/seeded); P1.4 Drift schema/migrations was accepted on 2026-12-30 and merged as `cd47a5d` (release `review-5a69780`); D-48 is confirmed. P1.8 quote curation was accepted on 2026-12-30 and merged as `70959af` (release `review-c8a1305`); D-49 is confirmed. P1.5 repository interfaces, the P1.7 aggregate baseline report, and the P1.9 D-06/D-08 decisions were accepted on 2026-12-30 and merged as `cc4f519` (release `review-97a4d6d`); D-06/D-08 are confirmed. The accepted P1.9 migrations (`sleep_logs.recovery_feeling`, goal lifecycle fields) are implemented at schema v2 on `review/p1.9-migrations` with a real v1 -> v2 migration test, pending review. P1.12 review and the P1.9 migration review remain open; P1.6 remote protection is pending. The `review/phase1-ci-wiki` line carries the D-35 review-only local account/profile preview with local JSON import (D-38); D-39 approves the mapped JSON as the public bundled starter. D-36/D-37 publish each `review/**` revision as an unstable GitHub pre-release (review APK + checksums) and reserve stable production releases for `v*` tags on `main` signed with a separate production key. No stable production release is cut from the current scaffold. D-38 adds review-gate local JSON import; D-39 adds the approved public starter JSON. F-014 remains inactive in production; the raw PDF and imported profiles stay local-only.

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

> Phase 1 reviewed branches may merge to `develop` incrementally. Phase 2 still waits for the
> Phase 1 checkpoint. The Approver resolves D-02/D-03 before P1.0; D-24 and D-31–D-34 are
> confirmed. The exercise scope is all 897 exercises + 24 groups/63 source-derived regions
> (61 muscle regions + 2 tendon regions), EN/ES.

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
| **23** | **Phase 1 Approver checkpoint** | Approver | Steps 12–22 complete | Design/schema/quotes/rules/analytics/wiki/citations/visual system/CI approved; no open blocker bug |

**Stop after step 23.** Phase 2 tasks without a valid F-ID or closed D-decision must not be dispatched.

---

## C. Phase 2 — Core Implementation

> Every Phase 2 branch starts from `develop` and remains unmerged until the Phase 3 checkpoint.
> If a feature proposal is rejected, remove its task from the queue rather than leaving placeholder
> code. No production code may reference `PF-###`.

| Step | Wave | Dispatch | Owner | Precondition |
|---:|---|---|---|---|
| **24** | A | **P2.0** profile/onboarding/settings; **P2.1** workout; **P2.2** nutrition; **P2.3** sleep + water; **P2.10** analytics engine | Coder + Data Analyst | Step 23 signed; F-IDs approved; P1.10/P1.11 contracts available |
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
| **32** | **P4.1** — merge Phase 2 branches into `develop`; rerun CI | Approver | Step 31 | `develop` clean; CI green |
| **33** | **P4.2** — release APK build (resolve D-04 signing first) | Coder | Step 32 | APK path, build log, version metadata |
| **34** | **P4.3** — merged-manifest/APK + static network audit | Tester | Step 33 | Zero `android.permission.INTERNET`; no runtime network dependency |
| **35** | **P4.4** — merge `develop` to `main`; tag `v1.0.0` | Approver | Steps 33–34 | Release tag, final commit, artifact linked |
| **36** | Close the loop: update PROGRESS, final risk review, archive test evidence | Planner + Tester | Step 35 | Completion entry; no open blocking bugs |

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
