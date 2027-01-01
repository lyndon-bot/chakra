# Phase 8 — Post-v1.1.0 Facelift and Owner Feature Wave

**Date:** 2026-12-31 (America/Mexico_City)
**Status:** **v1.2.0 published 2027-01-01** (tag `v1.2.0`, main commit `ff7359d`, run
`53101086901`, https://github.com/lyndon-bot/chakra/releases/tag/v1.2.0). Phase 8A/8B batches
1–3 and F-035 are included; the owner approved publication with current scoped F-022/F-028
content and approved F-034/F-027/F-032/F-031 for post-1.2.0 work. Earlier Phase 8A baseline:  Phase 8B first batch (F-020/F-021 feedback + points reveal, F-023 muscle
progress, F-029 local plate-color scan, F-033 tutorial) is implemented and integrated in the
**local 1.2.0+13 candidate**; both material Tester findings were fixed and the Tester gave the
first batch a final **done** verdict. Batch 2 (F-025/F-026/F-028/F-030) also has a Tester **done** verdict after fixes. Batch 3
(F-022) now has a Tester **done** verdict after boot catch-up/preference fixes; F-034/F-035 and
deferred gates remain pending. **No new production tag or release is authorized by this plan.**
**Owner direction:** the owner reviewed v1.1.0 and requested a modern facelift, missing
quote/progress surfaces, a dedicated workout mode with timers/durations carried into sharing, and
then a further feature wave (below). The owner asked for subagents and role discipline; the
Planner and Design/UX roles were consulted read-only, and their proposals are recorded here.

## Phase 8A — owner facelift (implemented in the current working tree)

- **Navigation:** removed the duplicate shell `AppBar`; one heading per destination; state-preserving
  fade/slide tab stack; modern `NavigationBar` styling; animated section/quote transitions and
  reduced-motion gates.
- **Visual system:** larger typed page headings, 24 dp cards with subtle depth, updated buttons,
  inputs, chips, segmented controls, tabs, sheets, dialogs, and snackbars while keeping the Zen
  palette.
- **Home:** date eyebrow + compact "Today" hero with quick actions, streak/balance, and last-7-day
  session count; a visible **Daily reflection** card with deterministic daily quote, next/browse, full
  attribution/license/gate copy; **Workout momentum** (last 7 days plus link to progress); then the
  existing avatar, economy, goals, charts, recap, and insight sections.
- **Quote system:** local quote library page (search, EN/ES, full provenance/license via
  `QuoteCardView`); Zen Awakening has a "Browse quote library" link even when no milestone has
  unlocked; daily card exists independently of milestone rows.
- **Progress:** Progress now has **Body / Cardio / Workouts**; Workouts aggregates completed manual
  and imported sessions by Monday–Sunday week with totals (sessions, minutes, completed sets,
  external volume, active days, kind breakdown) and animated weekly charts for sessions/minutes/
  volume over 4/12/26 weeks. No metric is invented when duration is absent.
- **Immersive Gym Mode:** starting a workout (Plan, Log, Home) opens a full-screen dark timer
  header + light content sheet, with an app-side elapsed timer, pause/resume, auto rest timer after
  a saved set (plan `restSeconds` or 90 s), ±15 s/skip controls, rest-complete cue, and a prominent
  bottom Finish. Finish persists the timer-derived minutes. Existing history editing keeps the
  standard light editor (manual duration/RPE/notes).
- **Share:** new-session durations flow into the existing local share card/caption (minutes stat and
  caption); share remains offline image + caption via Android's share chooser. No link-preview host
  or `INTERNET`.
- **Quick start:** Training → Plans has a dark quick-start card; Home has start/log meal/add water
  quick actions.
- **Tests:** new pure-domain tests for workout progress and widget tests for the daily quote/quote
  library, progress tab, focus-mode rest/±15/skip/duration, elapsed pause/resume, system-back
discard, and the retained light history editor. No production release asset is authorized by this
plan; the local candidate is documented in [PHASE8_EVIDENCE.md](PHASE8_EVIDENCE.md).

## Phase 8B — owner-approved feature wave (first batch implemented)

The Planner's proposal (see subagent return in the session record) allocated **IDs F-020–F-035**.
The owner approved the safe-first sequence and the scoped decisions below on 2026-12-31. The
Design/UX role supplied the haptic/feedback/reveal/notification/loader/tutorial/Gym Mode
specification. Phase 8A partially covered F-023/F-024/F-026; F-023 is now fully integrated.

| ID | Capability | Status / gate |
|---|---|---|
| F-020 | Central haptic-first feedback service; no custom audio dependency near-term | **Done** (first batch; Tester signed off): haptics default on, sounds off, Preferences toggles, injected platform. Device haptic feel/persistence remains manual QA. |
| F-021 | Activity confirmation animation + authoritative points/balance reveal from ledger events | **Done** (first batch; Tester signed off): ledger-only reveal, explicit-save scope, onSaved ordering, queue pairing, regression tests. |
| F-022 | Opt-in local daily-wisdom quote notification (not server push) | **Batch 3 Tester done** (local-only, off-by-default, 08:00 device-local, inexact, 60-day window, no boot catch-up); P1.8 legal/credits/ES copy gates remain. |
| F-023 | Muscle-group training-load/volume drill-down across months/years | **Done** (first batch; Tester signed off): adopted Data Analyst contract, 4th Progress tab, engine from both Home entries. |
| F-024 | Immersive active-exercise focus refinement | Phase 8A core implemented and reviewed through Phase 8A/batch Tester passes. |
| F-025 | Previous-performance autofill + contextual exercise suggestions | **Batch 2 Tester done**; implementation in local 1.2.0+14 candidate. |
| F-026 | Quick plan/start/mark-set executor | **Batch 2 Tester done** (in-memory quick list). |
| F-027 | Automatic set/rep timing capture for analytics | Implemented in develop (review pending): schema v5, explicit Start set + Mark rep, foreground-active timing, storage only (D-69). |
| F-028 | Form/injury-risk warnings | **Batch 2 Tester done as neutral load check**; owner threshold/surface approval + legal/Exercise Scientist/ES copy review pending. |
| F-029 | On-device meal-photo recognition & storage | **Done** (first batch; Tester signed off): scoped local plate-color scan, no food naming/calories/photo storage, MealEditor button. |
| F-030 | Per-exercise and session pause/stop for all timed kinds | **Batch 2 in-session slice Tester done** (set stopwatch, rest pause/dismiss, session banner, cardio stopwatch); persistence/timing still deferred. |
| F-031 | Shared exercise/machine queue with dual independent logging | Implemented protocol v2 in develop (review pending): consent-gated host queue/latest-set summary; B-011 passed; two-device UAT pending (D-70). |
| F-032 | Startup quote/animation loading screen | Implemented in develop (review pending): profile-gate quote view, no artificial delay; B-012 device measurement still open. |
| F-033 | First-run guided tutorial with replay | **Done** (first batch; Tester signed off): root auto-show after profile creation, Settings replay, accessible/reduced-motion. |
| F-034 | Preferences-only formula/math “explain” mode | Implemented in develop (review pending): read-only formula reference from live domain helpers; English-only/legal gate open. |
| F-035 | Cross-module consistency matrix | **Audited/done for approved batches** — [CROSS_MODULE_CONSISTENCY.md](CROSS_MODULE_CONSISTENCY.md) + `cross_module_consistency_test.dart`; deferred features excluded. |



### Owner decisions (2026-12-31)

- **Safe-first sequence approved.** Implement F-020 haptics/feedback, F-021 logged-activity
  confirmation + points reveal, F-023 muscle-group training-load trends, F-025 autofill/suggestions,
  F-026 quick planner/executor, F-030 in-session pause/stop, F-033 tutorial, and the approved scoped
  versions below in ascending risk order. Do not start schema-dependent timing, loading-screen, or
  shared-dual work until their gates close.
- **Notifications (F-022):** local scheduled notifications only; opt-in, off by default, default
  08:00 local, inexact delivery, no catch-up/streak shaming, `POST_NOTIFICATIONS` approved (plus a
  minimal boot-reschedule receiver if needed), no exact-alarm or network permission. P1.8 quote
  gate/content review still applies.
- **Meal photos (F-029):** local **plate-color scan** using the existing five-color meal model and a
  user-confirmed suggestion. No food naming, calories, nutrients, cloud processing, or stored photo
  unless separately approved. Prefer the existing local file-picker/system image picker; no new
  broad media permission.
- **Form/injury-risk (F-028):** only a **non-medical training-load/pace caution** derived from
  local history, with neutral wording and no diagnosis, injury score, force/form detection, or claim
  of safety. Still needs Exercise Scientist/legal review of final copy before release.
- **Shared dual mode (F-031):** defer until the physical two-phone B-011 check closes and the field
  list/consent copy is approved; no accounts, cloud, merged logs, combined rewards, or ranking.
- **Still deferred:** F-027 timing persistence/schema, F-032 startup loader (B-012), F-034
  preferences-only explain mode until its formulas stabilize. F-031 deferred as above.

### F-023 Data Analyst contract decisions (adopted)

The Data Analyst produced the muscle-progress contract. Within the owner-approved F-023 scope,
the Router adopted its recommended rules: strength volume/sets from the existing M-WRK-04 domain
(completed sets only; external/added-bodyweight load; no body mass inference); target-only
attribution split equally across target groups, with supporting groups receiving set counts only
and no double-counted volume; canonical approved taxonomy mapping (not owner-journal source
groups); current-taxonomy attribution label; calendar-month buckets aligned to local captured dates
(the 1/3/6/12/all selector changes visible month count, not a trailing aggregate); imported rows
included and labelled per D-53; missing mapping/volume remains unknown rather than zero; global
M-WRK-03/M-WRK-04 coverage gates retained; all-time view shows month buckets without an all-time
delta; inferred import-date confidence is not displayed. No schema change and no competing metric
engine. The headline should explicitly say this is training volume by muscle group, not muscle
size or medical advice.



### Owner decisions (2027-01-01)

- **v1.2.0 release approved:** merge `develop` → `main` and publish the production v1.2.0 release
  through the existing signed tag workflow. Owner accepted the current F-022 quote notification
  content (attribution/license/P1.8 gate; English-only) and current F-028 scoped neutral load
  check (25% week-prefix threshold, EN copy, Progress → Workouts, transient current-week dismiss).
  P1.8 legal/credits/ES review, final F-028 legal/Exercise-Scientist/ES review, and B-012 owner-
  phone confirmation remain documented gates/follow-ups for the release.
- **F-034:** approve proposed read-only Preferences-only formula reference fields; no editing/raw
  dumps/cheats. Post-1.2.0 work.
- **F-027:** authorize schema v5 design/implementation for automatic set/rep timing capture;
  dedicated timing/migration design required. Post-1.2.0 work.
- **F-032:** implement a real-boot quote loading view (no artificial delay) now that the owner has
  approved; post-1.2.0 with startup budget measurement.
- **F-031:** owner reports B-011 physical two-phone check passed; proceed with shared dual
  mode in a post-1.2.0 phase under the approved field/consent protocol.

### Required owner/Approver decisions

1. **IDs/scope:** approve/collapse F-020–F-035.
2. **Backup/privacy:** decide whether to disable Android backup or exclude DB/photos/health notes
   before claiming data cannot leave the device; the app currently has no `INTERNET`.
3. **Notifications (F-022):** confirm local scheduled notifications only; approve
   `POST_NOTIFICATIONS` and any boot-reschedule receiver; default time/quiet hours/off-by-default;
   which quote subset is eligible.
4. **Timing/pause persistence (F-027/F-030):** is app-kill resume required (forces schema v5)?
   Approve set-level timing, paused-time exclusion, and no per-rep sensor inference.
5. **Formula/injury-risk warnings (F-028):** drop, or explicitly narrow to cited user-entered
   constraint reminders after Exercise Scientist/legal review. No diagnosis/risk score/force/form
   detection will be invented.
6. **Meal photo (F-029):** name the licensed local model or approve only a local color-scan
   suggestion; approve camera/photo access, retention/delete, backup exclusion; no calories/nutrients.
7. **Shared dual mode (F-031):** define exact shared fields/consent/exit behavior and approve
   after B-011 physical-device confirmation; no merged logs/coins/ranking/cloud.
8. **Developer/explain mode (F-034):** approve exact fields/formulas and confirm read-only.
9. **F-023:** confirm “growth” means training-load/volume trend, not muscle size; decide imported
   history treatment and insufficient-data wording.
10. **Loader/tutorial/audio:** accept no fake loading delay, startup budget after B-012, tutorial
    content, and haptics-only default with system sounds opt-in (no custom audio near term).

## Role enforcement

- **Planner** produced the proposed feature graph, risk/decision list, and sequencing above.
- **Design/UX** produced motion tokens, feedback/disclosure patterns, notification permission UX,
  loader/tutorial composition, and Gym Mode hardening guidance.
- **Coder** is implementing Phase 8A in a single lane because it touches workout/theme/shell files.
- **Tester** must verify analyzer, full tests, and emulator flows before Phase 8A is called done.
- **Approver** (owner) must answer the decisions above before Phase 8B high-risk work and before
  any new production release.

**Non-claims:** no medical diagnosis/advice, injury-risk score, form correction, force detection,
muscle-size claim from training load, calories/nutrients from meal recognition, server push, merged
shared logs, combined rewards, phone lock/kiosk, or cheat/debug mutation. No new `INTERNET`
permission is permitted. No new production release/tag is authorized here.
