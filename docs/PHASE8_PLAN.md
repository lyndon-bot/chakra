# Phase 8 — Post-v1.1.0 Facelift and Owner Feature Wave

**Date:** 2026-12-31 (America/Mexico_City)
**Status:** Phase 8A (facelift) committed as `cc52acf` on `develop` (pushed), analyzer clean, full
tests passing (**677**), and Tester-reviewed with **review** verdict; it is a **local 1.2.0+12
candidate** awaiting owner direction. Phase 8B
(owner-requested feature wave) is planned and decision-gated. **No new production tag or release is
authorized by this plan.**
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

## Phase 8B — owner-requested feature wave (planned; decisions needed)

The Planner's proposal (see subagent return in the session record) assigns **proposed** IDs
F-020–F-035; these are not code-dispatched until the owner resolves the decision gates below.
The Design/UX role supplied the haptic/feedback/reveal/notification/loader/tutorial/Gym Mode
specification on the same date. The current facelift partially covers F-023/F-024/F-026 and must
be gap-reviewed before new work touches those screens.

| Proposed ID | Capability | Risk / gate |
|---|---|---|
| F-020 | Central haptic-first feedback service; no custom audio dependency near-term | Low; needs in-app feedback setting seam |
| F-021 | Activity confirmation animation + authoritative points/balance reveal from ledger events | Low; needs read-only ledger signal; never compute coins in UI |
| F-022 | Opt-in local daily-wisdom quote notification (not server push) | High: local notification plugin/channel, `POST_NOTIFICATIONS`, P1.8 quote gate, content review |
| F-023 | Muscle-group training-load/volume drill-down across months/years | Medium: F-015 metric contract, coverage/insufficient states, label as training load not muscle size |
| F-024 | Immersive active-exercise focus refinement | Low; gap-review current Gym Mode |
| F-025 | Previous-performance autofill + contextual exercise suggestions | Medium: approved exercise identity; no medical/injury inference |
| F-026 | Quick plan/start/mark-set executor | Low; gap-review current quick-start/focus flow |
| F-027 | Automatic set/rep timing capture for analytics | High: timing semantics, likely schema v5 + migration tests; no per-rep timing without explicit rep event |
| F-028 | Form/injury-risk warnings | Blocked: no injury/medical data, no form/force sensors; needs Exercise Scientist + legal + owner decision |
| F-029 | On-device meal-photo recognition & storage | Blocked/pending: need a licensed bundled model, camera/photo policy, retention/backup decision, and no calorie claims; a local plate-color scan is the only currently plausible safe scope |
| F-030 | Per-exercise and session pause/stop for all timed kinds | Medium: pause/stop persistence and scope; no nutrition timer; in-session slice possible without schema |
| F-031 | Shared exercise/machine queue with dual independent logging | High: versioned Bluetooth protocol, consent/fields, two-device proof; B-011 physical check not closed |
| F-032 | Startup quote/animation loading screen | Medium/high: real bootstrap refactor; do not add before B-012 startup measurement; P1.8 quote gate |
| F-033 | First-run guided tutorial with replay | Medium: root profile transition, Settings replay, accessible pages |
| F-034 | Preferences-only formula/math “explain” mode | Medium: read-only, no mutation/cheat/debug data; formulas must stabilize first |
| F-035 | Cross-module consistency matrix | Medium: applies feedback/logged reveal/pause/stop only where approved |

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
