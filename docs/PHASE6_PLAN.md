# Phase 6 — Owner-Directed Expansion (v1.1 Candidate)

**Started:** 2026-12-31 (America/Mexico_City), after the owner's v1.0.2 follow-up and the
owner-directed feature list quoted in D-53–D-59. Phase 6 is an owner-directed expansion of the
local-first app; it is not a v1.1.0 release authorization. Public production artifacts remain
zero-`INTERNET` and data-free under D-34/D-51. The owner journal stays local.

**Candidate status (2026-12-31):** a production-signed local **1.1.0+7** candidate is built,
analyzed, tested (**655 tests**), and emulator-verified on API 34 with owner data preserved; it is
**not tagged, merged to `main`, or published**. The +6 build included P5.2 wiki seeding and the
Bluetooth scan-grant fix and was the last build installed on both emulators for the paired-room
test. The +7 build adds the proposed P5.3 63-region mapping (data-only, design review pending) and
the P5.4 Profile → Sources & licenses screen with bilingual credits and bundled notices; see
[PHASE6_EVIDENCE.md](PHASE6_EVIDENCE.md) and [PHASE5_EVIDENCE.md](PHASE5_EVIDENCE.md). See [PHASE6_EVIDENCE.md](PHASE6_EVIDENCE.md).

## Objective

Make the daily app more complete and more alive without breaking the offline/local-first
boundary:

- let owner-imported workout sessions count toward analytics (D-53);
- make weight a trackable metric with optional body-fat percentage and self-rated muscle density
  plus derived lean mass (D-54);
- add cardio points and visual improvement (D-55);
- add an exercise video hand-off (D-56) and positional emphasis guidance (D-57);
- add a two-phone Bluetooth shared workout room (D-58);
- add local encouragement, interactive motion, and a proper app icon (D-59);
- include a small "another wave" of adjacent daily-use polish (Progress quick access, adaptive
  icon/splash, animated metric/chart interactions).

## Workstreams

| ID | Workstream | Owner | Acceptance |
|---|---|---|---|
| **P6.1** | Imported sessions in analytics | Coder | `M-WRK-01`–`M-WRK-04` include owner-imported sessions/sets; imported nutrition/sleep/water remain excluded; provenance and tests updated (D-53) |
| **P6.2** | Body composition | Coder | Schema v4 optional body-fat % (0–80) and self-rated muscle density (1–5); derived lean mass; Progress > Body logging, editing/deleting, trend charts; migration tests/snapshot (D-54) |
| **P6.3** | Cardio aspect | Coder | Deterministic local cardio points, daily/weekly visualizations, 7-day improvement, logging; no economy/medical claims (D-55) |
| **P6.4** | Exercise video links | Coder | 14 oEmbed-verified direct YouTube links + YouTube search fallback from the exercise detail page; external hand-off only; free of private data; zero-INTERNET production audit (D-56) |
| **P6.5** | Positional guidance | Coder | Curated position families compare approved target regions at runtime; explicit non-medical/non-guarantee copy (D-57) |
| **P6.6** | Shared workout over Bluetooth | Coder | Paired-phone host/guest room, live monkey stage + minimal workout summary + cheers; local logs stay local; scoped Bluetooth permissions. Verified across a paired API 34 + API 36 emulator pair on 1.1.0+6; +7 changes credits/assets only, so the room was not re-run; physical two-phone confirmation still recommended (D-58) |
| **P6.7** | Encouragement, motion, icon | Coder | Local encouragement card; shared page-transition/animations/tooltips; adaptive/legacy launcher icon and splash; tests/audit (D-59) |
| **P6.8** | Evidence and candidate gate | Coder/Approver | Full analyze/test, release build/permission audit, emulator smoke, docs, known limitations; explicit approval before any v1.1.0 tag/release |

## Rules and gates

- No v1.1.0 tag, merge to `main`, or public release without explicit Approver approval after this
  plan's evidence is reviewed.
- Production release APKs must keep zero `android.permission.INTERNET`. `url_launcher` is allowed
  only for the D-56 external YouTube hand-off; there is no in-app web view or network client.
- Bluetooth permissions are limited to connecting to already-paired phones: connect for hosting
  and the paired list, connect+scan for the guest RFCOMM path because the plugin calls
  cancelDiscovery. Scan is never-for-location on API 31+; the plugin's legacy location
  declarations capped at API 30 remain for older Android. Advertising is removed; Bluetooth
  hardware is optional. No app-driven discovery/listing of unpaired devices is added.
- Owner data stays local under D-51. The public artifact must not embed the owner journal, raw
  profile files, or the local database.
- Two-phone Bluetooth behavior cannot be fully verified without a second physical phone; that
  limitation must remain visible in evidence until the owner tests it.
- All new health-adjacent copy stays observational/general; no diagnosis, guarantee of muscle
  growth, calorie conversion, or medical advice.
