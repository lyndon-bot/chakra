# Phase 10 — Post-1.2.0 Bundle Evidence (F-027/F-031/F-032/F-034 + F-036)

**Date:** 2027-01-01 (America/Mexico_City)
**Owner direction:** D-68 — bundle F-036 with the remaining approved features before the next
production release; D-69/D-70 — explicit F-027 Start/Mark semantics and F-031 protocol-v2
shared scope. **Status:** implemented, analyzed, full-suite tested, Tester-reviewed, and **published in the v1.3.0 production release** on 2027-01-01 (tag `v1.3.0`, main merge `cda8555`, workflow run `53168022136`; see [PHASE12_V1_3_0_RELEASE_EVIDENCE.md](PHASE12_V1_3_0_RELEASE_EVIDENCE.md)).

## Feature commits and docs

| Feature | Implementation | Notes |
|---|---|---|
| F-034 read-only formula reference | `028f26d` (merge `041438d`) | Preferences-only entry; seven D-64 sections sourced from live domain helpers; no editing/debug/raw dumps. |
| F-032 real-boot quote loading view | `a71fcfe` (merge `32ba98d`) | Profile-gate loading surface; deterministic local quote/day index; attribution/license/P1.8 copy; honest fallback; no artificial delay. |
| F-027 automatic set timing | `eadf113` + `68260dc` (merge `c5feb66`) | Schema v5: `timing_active_ms` + `workout_rep_timings`; explicit Start set / optional Mark rep; monotonic foreground-active time; completed new sets only; no app-kill resume; storage only. |
| F-031 shared dual mode v2 | `3e4df1d` (merge `cbfaf74`) | Protocol v2-only hello/consent; host-owned queue (cap 20); per-person active-item completed-set count and latest reps/load/RPE; both-phone consent before any data; immediate revoke; no persistence/cloud/merged logs. |
| F-036 3D visual passes (bundled) | `cc903a6`, `73da7f8`, `512f324`, `38de8e0` | Owner-approved and merged; production how-to card, WebP idle optimization, copy/localization fixes; prior review candidate `review-9d4bb2a`. |
| Bundle docs/version | `173667a` | D-69/D-70, schema v5 docs, feature status updates, candidate version `1.3.0+18`. |
| Tester B-018 fixes | `83e156f`, `dba899e` | Malformed shared-workout presence/decoder hardening, session-count validation, F-027 rep-edit invariant, API docs. |

## Verification

- **Analyzer:** `$HOME/fvm/bin/fvm flutter analyze` — no issues found.
- **Full suite at `dba899e` (final code):** `flutter test` — **974 tests passed**. Per-branch
  evidence: F-032 full 923; F-034 full 924; F-027 final full 937; F-031 full 926; all after
  respective feature tests. Tester independently inspected the 974-test log and ran targeted
  checks; its final transcript confirmed B-018 can be marked done and F-031 PASS.
- **Tester targeted final fix:** 29 tests passed at `dba899e` (shared protocol 6, shared page
  12, workout repository 11). Malformed-input fuzz probes (Infinity, fractional/out-of-range
  stage, invalid nested types) produced zero uncaught exceptions.
- **Schema v5:** `test/drift_schemas/zen_monkey_v5.json`; 36 tables, 28 named indexes, 2 ledger
  triggers. Migration tests cover v1/v2/v3/v4 → v5 with data preserved, null timing/empty rep
  table on old rows, CHECK/cascade/unique behavior, and append-only ledger triggers intact.
  `docs/SCHEMA.md` records the final contract.
- **F-036 bundle:** prior F-036 review candidate, production how-to card, WebP idle assets, and
  owner-approved copy remain intact; v1.2.1 tag `efc2473` and main `e8163d2` were not altered.
  No `INTERNET` permission was added; production manifest unchanged.

## Device / emulator evidence (review builds)

The `1.3.0+18` review build at `173667a` was installed on both review emulators; subsequent
`83e156f`/`dba899e` changes are shared-protocol validation and an API-doc correction covered by
Tester/test evidence.

- **Emulators:** `emulator-5558` (existing review profile/data migrated to schema v5) and
  `emulator-5560` (fresh AVD `Pixel_8_API_36_Review2`); owner API 34 production data untouched.
- **F-034:** opened Profile → Edit profile & settings → "How Zen Monkey calculates things";
  read-only page rendered all sections with no edit controls.
- **F-027:** created a completed `3/4 Sit-Up` set from the set editor using Start set, two
  Mark rep taps, and Save. Pulled the review DB from `emulator-5558`: `PRAGMA user_version = 5`,
  36 tables, `workout_rep_timings` present, set timing `12602` ms, rep rows `1258` ms and `990` ms.
  This confirms live v4→v5 migration and persisted set/rep timing.
- **F-031:** paired the two review emulators via Android Bluetooth (`ZenReviewHost` /
  `ZenReviewGuest`); their MACs are 03:00:00:BB:BB:BB and 04:00:00:BB:BB:BB. Host started a
  room, guest joined, both saw the explicit consent screen naming the shared fields, and no room
  data appeared before both accepted. Host added `3/4 Sit-Up` (Bodyweight) to the queue; guest saw
  the queue read-only; host logged a 2-rep completed set; guest saw "Strength · 1/1 sets",
  active item, completed sets 1, and latest set "2 reps · None". Guest tapped Stop sharing; host
  showed "Your partner stopped sharing. The shared room is closed." and the queue/partner state
  cleared. No partner data was persisted (in-memory only).
- **F-032 / B-012:** boot quote view is covered by tests and profile-gate wiring; pre-runApp
  seeding was intentionally left unchanged. Cold-launch timing/phone confirmation for B-012
  remains an open gate.
- Evidence screenshots are local under `private/review/bundle-1.3.0/` (not committed).

## Known limits / gates

- B-018 is fixed and marked done; no production release approval is implied by this verification.
- F-031 counts per active queue item use the canonical exercise ID because `workout_set_logs`
  has no equipment column; two queue items with the same exercise would share counts. Queue
  equipment is shown as context. Equipment-aware counts would need later schema/contract work.
- F-027 rep timing is stored only when Mark rep count matches saved reps; editing reps preserves
  set timing and clears mismatched rep rows. Per-rep timing analytics need a Data Analyst metric
  contract and owner approval; no timing metric is displayed yet.
- F-032 real-boot view covers the Flutter profile-gate loading state, not pre-`runApp` seeding.
  B-012 remains open for device cold-start confirmation.
- F-034 copy is English-only; P1.8/F-028 legal, credits, and native-Spanish review gates remain
  documented. F-031 physical two-phone v2 confirmation remains recommended after the successful
  paired-emulator UAT.
- A fresh review pre-release from the final reviewed commit (and live emulator installation) is
  required before any production release; explicit owner approval is still required for the
  next production tag.
