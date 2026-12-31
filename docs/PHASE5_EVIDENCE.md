# Phase 5 — Post-Release Hardening Evidence

**Date:** 2026-12-31 (America/Mexico_City)  
**Plan:** [PHASE5_PLAN.md](PHASE5_PLAN.md)  
**Owner choices in force:** keep the owner journal local (D-51); public artifacts remain data-free
and zero-`INTERNET`; no v1.1.0 tag without a separate Approver decision. v1.0.2 implements the owner-approved
owner-import mapping/remap follow-up.

## 1. P5.0 — Owner-import crash hotfix (v1.0.1)

### Defect

The Approver reported that on a **Pixel 8 phone**, production v1.0.0 crashed after selecting the
correct `zen_monkey_owner_journal.json` in **Owner journal import** (the app disappeared to the
Home screen). The same file imported successfully on the API 34 emulator.

The locked `file_selector_android 0.5.2+6` native implementation has known upstream crash fixes
(null content-provider stream / failed local copy) in later `file_selector_android` releases, but
the fixed releases require Flutter 3.44/Dart 3.12 while this project remains pinned to Flutter
3.41.9/Dart 3.11.5. No phone-side logcat was available, so this is a targeted fix for the known
native-failure path, not a log-confirmed diagnosis of the individual Pixel 8 crash. The
production owner-import picker was moved to
[`file_picker` 13.6.3](https://pub.dev/packages/file_picker) (compatible with Flutter 3.41), which
returns a native file handle and reads file bytes only on request. Added guards:

- reject any selected name not ending in `.json` before reading;
- reject reported sizes above `OwnerJournalParser.maxBytes` (15 MiB) **before** reading bytes;
- stream unknown-size selections with a hard 15 MiB cap;
- catch stream/copy errors in the existing UI error path instead of throwing uncaught.

Fixed in commit `3122e00` (`fix: replace owner-import file selector with guarded file_picker`),
merged to `develop` at `5eb1beb` and released as `v1.0.1`. Version `1.0.1+2`.

### Automated verification

- `fvm flutter analyze` — no issues found.
- `fvm flutter test` — **623 tests passed** (no skips/deletions), including the new owner-import
  metadata-guard test and existing owner import preview/confirm/idempotency tests.
- `test/phase3_privacy_offline_test.dart` — passed; production dependency scan, no network APIs,
  production manifest still has no `INTERNET`, private owner data guard passes.

### Device verification (2026-12-31)

- **API 34 Pixel 8 AVD (`emulator-5554`):** official production v1.0.1 installed in place over
  v1.0.0 (same production key); owner profile/data survived the update (`Zen Coin balance 2060`,
  `Completed practice 103`). The new picker opened Downloads; selecting the owner JSON produced
  the expected preview (85 recorded + 18 inferred sessions), no crash.
- **API 36 Pixel 8 AVD (Android 16, clean):** official production v1.0.1 installed, local profile
  created, owner JSON pushed to Downloads, and the owner import preview rendered the expected
  recorded/inferred counts (85 / 18) without crashing. A clean headless AVD showed transient
  System UI startup ANRs, but the app import preview completed. This is partial API 36
  validation; the full P5.1 smoke/confirm pass remains to be completed.
- Wrong-file guard: the system picker can still show non-JSON files in the Downloads root despite
  extension filtering; the app rejects wrong extension/size metadata before parsing. This guard is
  covered by the new unit test; device testing of the rejection behavior remains part of the
  phone retest.
- **Phone retest:** the Approver later confirmed on 2026-12-31: "my import works now" after
  installing v1.0.1. B-009 is closed; the exact Pixel 8 logcat was unavailable, so the root cause
  remains the known locked `file_selector` native path rather than a log-confirmed diagnosis.

### v1.0.1 release audit

- Release: <https://github.com/lyndon-bot/chakra/releases/tag/v1.0.1> (stable, not draft/pre-release)
- Source: `main` merge commit `7447c5c`; tag `v1.0.1`
- Production workflow run:
  [53012496776](https://github.com/lyndon-bot/chakra/actions/runs/53012496776) — **success**
- Asset: `zen-monkey-production-v1.0.1.apk`, **75,572,636 bytes**
- SHA-256: `15207458cf4cd4be5b2ed2386149bcb08c267703aab2edf52b41db36c15dac4e`; downloaded
  checksum verified (`sha256sum -c` OK)
- Package/version: `com.lyndonbot.zen_monkey`, `versionName=1.0.1`, `versionCode=2`
- Permissions: only `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`; **zero `android.permission.INTERNET`**
- Signing certificate:
  `3446dedd5f3af11a81338ead1713767a3f3302db1c374b3ee8f68b503e27eef0` (production key)
- Private-data scan: no `review_profile.json` / `Workout.pdf`; approved `starter_profile.json`
  present; public artifact remains data-free.
- Dependency note: adds `file_picker` 13.6.3, `android_file_picker` 2.4.1, `file_picker_platform_interface`
  4.5.0, and desktop packages that are not exercised by the Android production build. No manifest
  permission was added.
- CI: `develop` commit `5eb1beb` passed analyze/test and release-manifest-audit. The `main` commit
  `7447c5c` CI run failed at its release-manifest-audit "Build release APK" step while the
  production release workflow built and audited the same source successfully; the identical tree
  on `develop` and a local unsigned `flutter build apk --release` both build. A fresh CI run on the
  following `main` docs commit `1a5b168` completed **success**, confirming the failure was a
  runner-level flake.

## 2. P5.5 — Owner-approved imported-exercise mapping, muscle groups, and remap (v1.0.2)

### Owner direction

After confirming v1.0.1's import worked, the Approver reported that imported entries did not map
to approved exercises or show affected body parts. Asked to choose between approximation and
manual review, the Approver directed: **"show their muscle groups and match everything allow me
to remap in app as well"**. The owner explicitly accepted automatic best-effort matching plus
in-app remapping.

### Implementation

- **Schema v3:** new local `owner_import_entries` table (35th table, 28th index) stores per-session
  source exercise entries, source names/keys, the journal's own muscle-group JSON, the mapped
  canonical exercise ID, mapping method (`canonical_id`/`normalized_name`/`similarity`/`manual`/
  `unresolved`), reported sets/reps/load, and timestamps. The v2->v3 migration adds only this
  table and its index; existing v2 tables, rows, indexes, and ledger triggers are untouched.
- **Source muscle groups:** `OwnerJournalEntry.groups` captures each entry's journal muscle tags.
  The importer stores them; the session UI shows them as “Journal muscle groups” chips.
- **Mapping:** the existing canonical-ID/normalized-name path remains first. A deterministic
  fallback then scores every approved exercise by journal muscle-group overlap and name tokens;
  curated common aliases (for example deadlift, pull-down, hip-abduction, curls) improve defaults.
  Lower-confidence results are labelled “Auto-matched by name and muscle groups” and can be
  remapped. A name with no group or name signal stays unresolved honestly.
- **UI:** imported sessions now show an “Imported source exercises” section with each source
  label, its source muscle groups, the mapped exercise, its target/supporting body-part chips,
  an **Affected body parts** action that opens the existing body map/detail, and **Remap**.
  `WorkoutSessionPage` loads stored entries per session through the importer; manual sessions are
  unchanged.
- **In-app remap:** each source label has a stable normalized key. Remapping updates every stored
  entry with that key (across all imported sessions), persists `mapping_method='manual'`, rebuilds
  only imported sets for affected sessions, preserves manual sets and the append-only reward
  ledger, and is reused by future imports. `Training -> Log -> Exercise mappings`
  (`OwnerImportMappingPage`) lists unique source labels with counts, journal muscle groups,
  current mapping/body parts, search, and the same Remap action.
- **Existing imports:** sessions imported by v1.0.1 have no stored source entries. Re-running the
  owner import adds the entries and rebuilds their imported sets; existing rewards are not
  duplicated. The session page shows a re-import hint until this is done.

### Local verification

- Owner private file (read-only analysis; no raw content committed): **957 exercise entries** —
  **37** by approved `canonical_id`, **665** by normalized name/curated alias, **255** by
  name + muscle-group similarity, **0 unresolved**. This is 255 entries the owner can review and
  remap; no exercise was fabricated as an exact source canonical ID.
- Full owner import in an in-memory test database: **103 sessions**, **957** stored entries,
  **2,545** sets; **101** sessions have sets, **2** contain only non-exercise/cardio entries.
  Rewards remain 103.
- Emulator (API 34, official chain): local production v1.0.2 built, installed over v1.0.1, and
  re-imported in place. The import report showed sessions created 0, sessions already imported
  103, sets created 2,545, rewards awarded 0, rewards already recorded 103. The live DB after
  re-import: schema user_version 3; workout_logs 103; workout_set_logs 2,545;
  owner_import_entries 957; zen_transactions 103; total 2,060 coins. Existing owner data was
  preserved; a backup of the pre-upgrade v1.0.1 database is in gitignored
  `private/backups/zen_monkey_production_v101_2026-12-31.sqlite`.
- Emulator UI check: the imported session displayed source names, journal muscle-group chips,
  mapped exercise/body-part chips, and the Affected body parts/Remap actions. Training -> Log
  displayed the Exercise mappings entry; the global mapping manager listed source labels with
  entry/session counts, journal muscle groups, mapped exercise/body parts, and Remap. Remap
  behavior (update all matching entries, rebuild sets, preserve rewards) is covered by
  `test/owner_journal_importer_test.dart`; the UI flow (pick a remap, update persistence, and
  manager filtering) is covered by `test/owner_import_ui_test.dart`.
- Automated checks: `fvm flutter analyze` clean; full suite **629 tests passed**, including new
  parser/mapper/importer/schema-migration/UI mapping tests.
- API 36: v1.0.2 was not re-run on the API 36 AVD; P5.1 full validation remains open.

### v1.0.2 release audit

- Release: <https://github.com/lyndon-bot/chakra/releases/tag/v1.0.2> (stable, not draft/pre-release)
- Source: `main` merge commit `5d661b8`; tag `v1.0.2`
- Production workflow run:
  [53025938682](https://github.com/lyndon-bot/chakra/actions/runs/53025938682) — **success**
- Asset: `zen-monkey-production-v1.0.2.apk`, **75,867,624 bytes**
- SHA-256: `3a0cd47a99fcc148f8e094d6d43bd00d29b8530d03a18c37ce3cc274e2e0535a`; downloaded
  checksum verified (`sha256sum -c` OK)
- Package/version: `com.lyndonbot.zen_monkey`, `versionName=1.0.2`, `versionCode=3`
- Permissions: only `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`; **zero `android.permission.INTERNET`**
- Signing certificate:
  `3446dedd5f3af11a81338ead1713767a3f3302db1c374b3ee8f68b503e27eef0` (production key)
- Private-data scan: no `review_profile.json`, `Workout.pdf`, `owner_journal`, or `zen_monkey.sqlite`
  bundled; approved `starter_profile.json` remains the only profile-shaped public asset.
- CI: `main`/`develop` commit `5d661b8` CI passed (analyze/test + release-manifest audit) before
  the tag. The official asset was installed in place over the emulator's local v1.0.2 build;
  version 1.0.2 remained and the schema v3/owner row/set/coin counts above were unchanged.
- Phone confirmation is still needed for the new mapping/remap UI; B-010 remains `in_progress`
  until then.

## 3. P5.1 — API 36 full smoke (Phase 6 1.1.0+4 candidate)

**Acknowledgment:** this was run after the Phase 6 candidate was built, not as a separate run of
the official v1.0.2 artifact. It validates the current production-signed candidate on a clean
Android 16 AVD and closes the previously partial P5.1 smoke for the candidate.

- AVD: `Pixel_8_API_36`, Android 16, SDK 36, headless (`-no-window -gpu
  swiftshader_indirect -port 5556`), cleanly booted with `-wipe-data`; clean boot took ~5 min
  (headless/software rendering) and a transient System UI ANR appeared; it was dismissed with
  "Wait". No `ANR in com.lyndonbot.zen_monkey` or `FATAL EXCEPTION` was observed in logcat.
- Installed production-signed **1.1.0+4** (versionCode 4, normal install) — no crash.
- Onboarding: created a local profile (synthetic display name; device timezone default; usage
  events off); Home loaded with the new icon assets and monkey avatar.
- Owner import: pushed the private `review_profile.json` to Download as
  `zen_monkey_owner_journal.json`; the file picker opened; preview reported **85 recorded-date
  sessions, 18 low-confidence inferred-date sessions, 0 skipped sessions, 0 duplicates**, plus
  **2,545 sets across 101 sessions with resolved sets and 2 without**; warnings matched the API 34
  import. Confirmed with the default Steady effort.
- Import result: **103 sessions created, 0 already imported, 2,545 sets created, 103 workout
  rewards awarded, 0 rewards already recorded, 0 not recorded, 0 duplicate sessions, 239 undated
  entries skipped**. Database after import: `user_version=4`; `workout_logs=103`;
  `workout_set_logs=2,545`; `owner_import_entries=957`; `zen_transactions=103`; sum 2,060 coins.
- Core smoke: Training Plans loaded; Training → Log showed imported sessions and Exercise
  mappings/Shared workout; Nutrition loaded meal colors; Wellbeing loaded Sleep & water; Profile
  loaded settings. No app crash or fatal log entry.
- Evidence storage: screenshots/log excerpts remain local test artifacts; the private journal
  itself stays out of Git/APKs. The API 34 owner emulator was returned to its restored 1.1.0+4
  Home state after this run.

## 4. P5.2 — Production wiki-table seeding (Phase 6 1.1.0+7 candidate)

Implemented `DriftWikiSeeder` (`lib/data/repositories/drift_wiki_seeder.dart`) and wired it into
the local boot path after the approved quote seed. It reads only the accepted local
`exercise_wiki.json`, `muscle_wiki.json`, and `wiki_terms.json` assets, validates the accepted
dataset ids/states, claim/citation/term counts, review states, unique ids/keys, alias targets, and
the direct journal + institutional pair for every non-E4 claim, then writes the accepted wiki
tables in one local transaction. It makes no network or permission change and writes no profile,
starter, owner-import, workout, or economy data.

Seeded tables (schema remains **v4**; no migration):

| Table | Rows | Notes |
|---|---:|---|
| `wiki_claims` | 2,985 | 174 muscle + 2,691 exercise + 120 term claims; deterministic IDs; claim text keys from assets or generated `wiki.claim.<claim-id>.claim` for muscle claims |
| `wiki_citations` | 106 | unique citation ids merged across the assets; generated `wiki.citation.<citation-id>.takeaway` keys |
| `wiki_claim_citations` | 4,115 | direct `citation_ids` only; E1–E3 claims retain their journal + institutional links |
| `wiki_terms` | 120 | all accepted glossary/equipment/workout-structure terms |
| `wiki_term_aliases` | 748 | single-target `wiki_term` aliases only; the 190 multi-target/muscle-source aliases are not storable in the schema's term FK and remain asset-only per the asset seeding contract; `hotlink_enabled` is preserved (301 hotlinks) |
| `localized_text` | 12,402 | EN/ES claim texts/caveats, citation takeaways, exercise summaries/technique prose, exercise names, and term labels/summaries; values are copied, not generated |

The seeder is idempotent: a pass checks the accepted table counts and returns `skipped: true`
without parsing the large assets when they already match. Otherwise it validates the complete
asset set before writing, then atomically replaces the wiki tables and wiki-keyed localized text
while preserving all other tables (including taxonomy localized text; the test inserts such a row
and verifies it survives a forced refresh). It is non-fatal at startup: if it cannot seed, the
asset-backed wiki UI remains available. Existing wiki reads/search remain the accepted local
in-memory asset scan from P2.12; a full-text DB search switch was not part of this P5.2 seeding
acceptance and is not claimed. Seeded alias/label lookups are verified by test.

Verification:

- `test/drift_wiki_seeder_test.dart` — accepted counts, explicit claim/citation joins, E1–E3
  direct journal + institutional pair, term/alias and hotlink lookups from seeded tables,
  localized term/exercise text, second-pass skip, forced-refresh repair, and preservation of
  non-wiki localized text. Full suite **655 tests passed**; analyzer clean.
- Current local candidate **1.1.0+7** (versionCode 7) production-signed: **79,355,217 bytes**,
  SHA-256 `49fe27597d6c3bdd53e84c426f3b727c7e0bc9dd71d1f7f49e4a567f24faee7f`; production
  certificate, zero `INTERNET`. P5.2 seeding was introduced on 1.1.0+5 (versionCode 5, 78,929,629
  bytes), carried through +6 (Bluetooth scan-grant fix), and remains in +7. See
  [PHASE6_EVIDENCE.md](PHASE6_EVIDENCE.md) §4.1 for the paired API 34 + API 36 room test.
- API 34 production-signed update over 1.1.0+4 preserved owner data and seeded on first launch:
  cold start 5.9 s including seeding; second launch 4.1 s via the count fast path; no crash. DB
  after seeding: schema v4, `wiki_claims` 2,985, `wiki_citations` 106, claim links 4,115,
  `wiki_terms` 120, aliases 748, `localized_text` 12,402; owner data still 103 logs / 2,545 sets /
  957 mapping entries / 2,060 coins. A second launch left all counts unchanged (claim IDs 1–2,985).
- API 36 was validated for the prior 1.1.0+4 candidate in §3; 1.1.0+5 was installed over that AVD's data and seeded the same wiki counts. 1.1.0+6 was then installed on both API 34 and API 36 for the paired Bluetooth room test; 1.1.0+7 was installed on API 34 only.

Known P5.2 limits: the DB schema has no claim/citation stable-ID columns (asset ids are mapped
through deterministic key/ID conventions), no direct/indirect citation flag (only direct links
seeded), and no storage for multi-target/muscle aliases (they remain asset-only); search remains
the accepted asset-backed local scan.

## 5. P5.3 — Proposed 63-region body-atlas mapping (Design review pending)

Added `assets/data/body_region_visual_map.json` and the read-only loader
`lib/data/repositories/body_region_visual_map.dart`. The map covers exactly the 63 canonical
regions and their 24 owning groups, using only stable IDs present in the approved vendored
`flutter_body_atlas 0.2.3` SVGs (`body_front.svg` / `body_back.svg`). It is marked
`status=proposed_mapping`, `review_state=design_review_pending` and is **not yet wired into
runtime day-to-day highlighting**.

- **28 regions mapped** to exact IDs (for example deltoid heads, trapezius parts, latissimus,
  infraspinatus, biceps heads, triceps heads, brachioradialis, pronators, sternocleidomastoid,
  gluteus maximus/medius, sartorius, quadriceps heads, gracilis, hamstrings, tibialis anterior,
  and iliotibial tract).
- **35 regions unresolved** with explicit reasons: whole-muscle-only art (upper/mid chest,
  gastrocnemius heads), absent deep muscles (e.g. pectoralis minor, transversus abdominis,
  soleus, popliteus, iliopsoas), missing canonical components (adductor brevis, fibularis
  brevis, forearm groups), and rectus segments whose upper/lower canonical split has no approved
  visual rule. No geometry was added or edited.
- Tests: `test/body_region_visual_map_test.dart` validates the 63-region/24-group coverage,
  every front/back ID against the actual SVG IDs, bilateral pairs, unresolved reasons, and
  representative mappings. Current working tree full suite: **655 tests passed**; analyzer clean.
- The proposal is included in the 1.1.0+7 candidate APK as data-only. Design review and runtime
  region highlighting remain open.

## 6. P5.4 — Visible credits, source notices, and EN/ES chrome audit (human review pending)

Profile now has a **Sources & licenses** entry opening `CreditsPage`
(`lib/features/profile/credits_page.dart`). It shows the required visible credits, including the
exact RepDB credit ("Exercise data by RepDB (repdb.co)"), RepDB, Humanome/founden-bot
muscle-map, free-exercise-db, flutter_body_atlas/Ryan Graves, the Fivefold Garden monkey art,
muscle/exercise wiki sources, quote-library sources, video-link provenance, local-only/Bluetooth
behavior, package licenses, project terms, and the not-medical-advice notice.

- The page has an **English/Español** toggle. The full credits copy is available in both
  languages; the Spanish copy is project translation pending native review.
- **Open notices & software licenses** registers seven bundled content notices through Flutter's
  `LicenseRegistry` and opens `showLicensePage`; package licenses come from the app's dependency
  graph. The bundled notices are `docs/licenses/REPDB.md`, `FREE_EXERCISE_DB.md`,
  `MUSCLE_MAP.md`, `FLUTTER_BODY_ATLAS.md`, `MUSCLE_WIKI_CITATIONS.md`, `QUOTE_SOURCES.md`, and
  the consolidated `docs/ATTRIBUTIONS.md`. They are plain local assets; no network permission or
  launcher import is added.
- **EN/ES chrome audit:** quotes (62 EN/ES cards) and wiki/exercise content already carry approved
  English and Spanish content; the new credits screen is fully bilingual. The remaining primary
  chrome — tabs, onboarding, settings, workout logging, shared workout, encouragement, profile
  summary — is still English-only, so the app is not claimed to be fully localized. Native-Spanish
  review of all chrome and content remains an owner gate.
- **Automated/device checks:** `test/credits_page_test.dart` covers notice assets, license-registry
  registration, required visible credits, the Spanish switch, and navigation from Profile. Full
  suite **655 tests passed**; analyzer clean. On API 34, the release +7 build opened Profile →
  Sources & licenses, switched to Spanish, and opened the license page, which listed all seven
  "Zen Monkey — …" notices. Owner data was unchanged (103 logs / 2,545 sets / 957 entries / 2,060
  coins). A post-install cold start took about 7–9.5 s on this emulator and one very early tap
  during loading triggered a transient input-dispatch ANR (B-012); no app crash/FATAL EXCEPTION
  occurred and the warm relaunch/credits/license interactions completed without ANR. 1.1.0+7 was
  also installed on API 36 (Android 16); the app reached Home/Profile after a ~20.6 s cold launch,
  but that AVD then produced repeated System UI / `system_server` ANRs and the credits interaction
  could not be completed there. This is recorded separately from the app-level B-012 event.
- **Handoff:** legal review of the notice screen/terms and native-Spanish review are explicitly
  left open for the Approver; this evidence does not self-approve them.

## 7. Remaining Phase 5 work

- P5.3 Design review of the proposed 28/35 visual-ID mapping and runtime region-highlight wiring.
- P5.4 legal review of the visible credits/notices and native-Spanish review/localization of the
  remaining English chrome (the credits screen itself is bilingual).
- P5.5 continued owner-import feedback only as directed; v1.0.2 mapping/remap is implemented and
  awaiting owner phone confirmation.
- P5.6 v1.1.0 release candidate and explicit Approver tag decision.

Known gates from [PLAN.md](PLAN.md) remain open: P1.6 remote branch protection, P1.8 legal/credit
and native-Spanish review, and the review/wiring of the proposed 63-region visual-ID mapping.
