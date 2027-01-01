# Release channels

**Status:** Unstable review channel active; **stable production v1.2.1 published 2027-01-01** (tag `v1.2.1`, release commit `efc2473`, run `53109029739`, https://github.com/lyndon-bot/chakra/releases/tag/v1.2.1). Published artifact: `zen-monkey-production-v1.2.1.apk`, 83,948,550 bytes, SHA-256 `fa50b22b4fef40e9432b83b53a3c39238011f38ca063379ac19fccf36924ddd6`, production certificate `3446dedd…eef0`; checksum verified and the APK installed over the owner API 34 app with local data preserved (103 logs / 2,545 sets / 957 owner entries / 2,060 coins / 62 quotes / schema 4). It is a bugfix release for B-017 (one exercise-detail header) and includes the v1.2.0 production feature set; its GitHub release notes carry the corrected v1.2.1 section. Earlier stable releases: v1.2.0 published 2027-01-01 (run `53101086901`, commit `ff7359d`; its legacy release body still shows v1.1.0 highlights), v1.1.0 published 2026-12-31 (run `53061486010`, release commit `e5801c2`), and v1.0.2/v1.0.1/v1.0.0 on 2026-12-30. F-036 3D visual passes were owner-approved on 2027-01-01 and merged to `develop` (merge `cc903a6`) but have no production release yet; review pre-releases [review-36ae4c7](https://github.com/lyndon-bot/chakra/releases/tag/review-36ae4c7) and [review-32560f1](https://github.com/lyndon-bot/chakra/releases/tag/review-32560f1) are unstable. F-036's latest review candidate is [review-9d4bb2a](https://github.com/lyndon-bot/chakra/releases/tag/review-9d4bb2a); the owner chose to bundle F-036 with the remaining approved features F-034/F-027/F-032/F-031 before its production release. The next bundled candidate is implemented and Tester-verified on develop at `dba899e` (version `1.3.0+18`; F-036 + F-027/F-031/F-032/F-034); it is not a production release. On 2027-01-01 the owner approved and selected the Production v1.3.0 release after T5 Tester PASS (D-71); T5 is recorded as the owner-approved F-036 interactive-motion extension, and v1.3.0 release preparation is in progress from the merged develop/main state. All production versions share the production key and update in place.
**Workflows:** [`.github/workflows/review-release.yml`](../.github/workflows/review-release.yml),
[`.github/workflows/production-release.yml`](../.github/workflows/production-release.yml)  
**Releases page:** <https://github.com/lyndon-bot/chakra/releases>

## Channel matrix

| Channel | Trigger | GitHub Release | Tag | Assets | Signing key |
|---|---|---|---|---|---|
| **Unstable review** | Push to `review/**`, or `workflow_dispatch` | **Pre-release** | `review-<7-char-commit>` | `zen-monkey-review-profile-<sha>.apk`, `SHA256SUMS-<sha>.txt` | `REVIEW_KEYSTORE_*` |
| **Stable production** | Semver tag `vMAJOR.MINOR.PATCH` on `main` | Normal release | `vMAJOR.MINOR.PATCH` | `zen-monkey-production-vX.Y.Z.apk`, `SHA256SUMS-vX.Y.Z.txt` | `PRODUCTION_KEYSTORE_*` |

The review workflow runs analysis/tests, builds the profile-mode review APK with the stable review
key, audits its permissions and contents, and publishes a GitHub **pre-release**. It no longer
attaches a production APK (D-37).

The production workflow only runs for a semver tag whose commit is on `main` and whose tag matches
the `version` name in `pubspec.yaml`. It builds the release-mode production APK with the production
key, audits zero `INTERNET`, and publishes a normal GitHub Release. The production entrypoint is
the full Zen Monkey app (`lib/main.dart`). **Stable release
[v1.0.2](https://github.com/lyndon-bot/chakra/releases/tag/v1.0.2)** (schema v3 owner-import
mapping, source muscle groups, and in-app remap) was published from `main` merge `5d661b8`
(feature commit `0cdbcb2`) by run `53025938682` on 2026-12-31; see
[PHASE5_EVIDENCE.md](PHASE5_EVIDENCE.md). Stable
[v1.0.1](https://github.com/lyndon-bot/chakra/releases/tag/v1.0.1) (owner-import crash hotfix
over v1.0.0, `7447c5c`, run `53012496776`) remains available, as does the initial stable release
[v1.0.0](https://github.com/lyndon-bot/chakra/releases/tag/v1.0.0) at `adef190` (run
`52903572499`, 2026-12-30); see [PHASE4_RELEASE_EVIDENCE.md](PHASE4_RELEASE_EVIDENCE.md).

**Stable release [v1.1.0](https://github.com/lyndon-bot/chakra/releases/tag/v1.1.0)** was published
from `main` commit `e5801c2b2f0216d0c9fdcd5a56a20b75dbdc20ee` by production run `53061486010` on
2026-12-31 (2027-01-01 UTC), after explicit owner approval of a production GitHub release and
image+caption sharing via Android's share sheet. It includes the Phase 6 owner-directed expansion
(D-53–D-59), P5.1/P5.2 API-36 and wiki seeding, P5.3's design-review-pending 63-region visual-ID
mapping (28 mapped / 35 unresolved; data-only, not yet wired to highlighting), P5.4
Profile → Sources & licenses bilingual credits/notices, the Bluetooth scan-grant fix, and Phase 7:
locally rendered workout share cards handed to Android's share chooser for WhatsApp; interactive
muscle-group coverage images; broader finite image/number/chart motion; and a stable per-profile
seeded monkey appearance that evolves with practice, activity mix, streak, visual levels, and
progression stage. The APK has zero `INTERNET`; no link-preview host, upload, or account is added.
Local checks: analyzer clean, 668 tests, production-signed candidate and published APK audited,
published artifact installed over API 34 owner data with all data preserved. Published APK:
79,936,270 bytes, SHA-256 `1d850a6755040d121ca343b627b9dbf33b74d362462465ea88d95243fb1f2ed3`.
See [PHASE7_EVIDENCE.md](PHASE7_EVIDENCE.md), [PHASE6_EVIDENCE.md](PHASE6_EVIDENCE.md), and
[PHASE5_EVIDENCE.md](PHASE5_EVIDENCE.md). Legal/native-Spanish review, P5.3 design review/wiring,
B-010/B-011/B-012 device confirmations, and P1.6 branch protection remain open follow-ups and
were not waived by the release approval.

Both workflows explicitly reject release assets that contain a profile file, seed, or raw journal.

## Stable signing

The signing keys are outside the repository. They are backed up locally (gitignored) at
`private/signing/` and stored as repository Actions secrets:

| Secret | Used by |
|---|---|
| `REVIEW_KEYSTORE_BASE64`, `REVIEW_KEYSTORE_PASSWORD` | Unstable review pre-release |
| `PRODUCTION_KEYSTORE_BASE64`, `PRODUCTION_KEYSTORE_PASSWORD` | Stable production release |

Aliases are fixed as `review` and `production`. The review and production keys are separate, and
the workflows fail if the expected certificate fingerprint is not found on the built APK:

- Review: `1B:DD:88:91:2B:D3:2E:F1:F9:44:C9:0E:BA:F6:3B:A0:A3:DB:2A:87:FF:2A:89:7D:FC:57:11:6B:D0:20:CF:48`
- Production: `34:46:DE:DD:5F:3A:F1:1A:81:33:8E:AD:17:13:76:7A:3F:33:02:DB:1C:37:4B:3E:E8:F6:8B:50:3E:27:EE:F0`

Future review pre-releases are signed with the same review key, so they can update over one
another. The earlier `review-bddff18` and `review-b6cb20e` releases were signed with a per-run
GitHub-hosted debug key and are now marked pre-release as legacy; moving to the first stable-key
review release requires one uninstall of the old app. A signature mismatch should never be resolved
by disabling verification; block the release and check the signing secrets instead.

Never commit a keystore, password, or recovered key. If a key is suspected compromised, stop release
publication, rotate both the key and its secret, and record the new fingerprint here.

## Review data import

The unstable review APK includes **Import local data file** on the Account/Profile screens. It opens
the Android system file picker, validates the chosen JSON, and copies the mapping into the app's
on-device support storage. The import works before or after creating the local review account, but
the data is only displayed after unlock. It makes no network call; invalid files are rejected and
the previous local profile is kept.

The import is review-only (D-38). It does not activate production F-014 history import.

## Data boundary

The mapped journal JSON is approved as **public bundled starter data** (D-39) at
`assets/data/starter_profile.json`. The review app falls back to it only when no local profile or
imported file exists. The raw PDF, imported profile files, private account/device data, and private
screenshots remain local-only and are never committed or uploaded. This starter asset is the sole
approved exception to the otherwise data-free public release rule. First-profile activation/import
remains a separate production task (D-37/D-39); F-014 runtime import is not enabled by the release
workflow.

Per D-40–D-43, the review build also bundles `assets/data/exercise_muscles.json` (reference muscle
maps for all 897 exercises) and the warm body-map base/highlight layers. Those are derived from
the pinned public exercise/atlas sources, contain no user profile data, and are not a privacy
exception. The starter profile now carries best-guess early dates (`inferred_sessions`, low
confidence) and parsed training-load estimates; both are labelled estimates, and the raw undated
source remains in the file for provenance. No raw body-weight values were added.

The exercise-detail prototype is review-only. Saved effort tiers (`Light`/`Steady`/`Hard`),
hot-swap choices, and the append-only Zen Coin ledger are stored in on-device app-support storage
and are not uploaded or inserted in release assets. Production scope requires the pending F-ID
reconciliation described in PLAN D-40.

The follow-up review build bundles `assets/data/exercise_howto.json` (English step-flow text from
the pinned public-domain free-exercise-db JSON plus two review-authored gap fill-ins), `assets/exercises/repdb/` (411 RepDB free-tier
flat illustrations for 304 exercises, with the required visible credit "Exercise data by RepDB
(repdb.co)"), and the accepted source/license notices under `docs/licenses/`. These are public
reference assets, not profile data. Free-exercise-db image files are intentionally not bundled
because their copyright is unresolved. The five monkey stage SVGs are original project artwork.
The review ledger starts empty; imported/starter history never earns retroactive coins, and the
economy UI only has exercise/workout completion as a live trigger (D-07/D-46).

The P1.4/P1.8 review line also bundles `assets/data/quotes.json` (62 accepted P1.8 quotes with
original-language excerpts, EN/ES renderings and commentary, source editions, licenses, and
provenance). It is public reference content, not personal data. The quotes are not wired into
F-006/P2.6 and the quotes table is not seeded; source/legal/credit review is tracked in
[QUOTES.md](QUOTES.md) and [ATTRIBUTIONS.md](ATTRIBUTIONS.md).

The accepted `review-97a4d6d` line adds the P1.5 repository interface contract, the P1.7
aggregate baseline report, and the P1.9 D-06/D-08 decisions (merged as `cc4f519`). It adds no
personal profile data, runtime import seed, or production SQL repositories. The follow-up P1.9
schema v2 migration was accepted and merged as `3f3fce4`; it adds the explicit `v1 -> v2`
migration (`sleep_logs.recovery_feeling`, goal metric/lifecycle fields), v2 snapshot/migration
tests, and aligned P1.5 contracts. Schema v2 is current, and the line adds no production
repository implementations or P1.12 content.

The P1.12 wiki dataset was accepted and merged as `9d3a18d`, with acceptance UI labels as
`ec72f17` and dataset acceptance states as `f6f2c89`. It adds `assets/data/muscle_wiki.json`,
`exercise_catalog.json`, `exercise_wiki.json`, and `wiki_terms.json`, with deterministic
validation tests and completeness reports. Review states are approved for 174 muscle claims,
2,691 exercise claims, and 120 term claims; citations remain `reviewed` (104 muscle, 106
exercise, 0 term); evidence grades/caveats are unchanged (muscle E2/E3/E4 = 96/54/24; all
exercise/term claims E4; no E1 exercise/term claims). The assets are public reference content,
not raw personal data. P2.12 runtime search/hotlink UI is implemented and P5.2 (2026-12-31) seeds
the accepted wiki tables locally at startup; search remains the accepted asset-backed local scan.
Spanish prose/aliases are machine-assisted and remain a localization caveat.

The full Phase 2 production feature set (P2.0–P2.8 and P2.10–P2.15) was integrated and merged to
`develop` in Wave A/B/C. The latest published review build is `review-8b6e842`, a production-app
preview containing owner journal import (D-50), body-image exercise search (P2.15), goals, insights,
workout structures, exercise/muscle wiki UI, avatar, economy/scoreboard, milestones/quotes, and
charts. Phase 3 was accepted by the Approver on 2026-12-30; the B-008 library-scroll regression was
fixed and verified before the release. **No production profile or journal data is seeded into
public artifacts**; stable v1.0.0, v1.0.1, and v1.0.2 were published data-free, and the owner's
private journal continuity is local-only per D-51/D-52. v1.0.1 replaces v1.0.0's owner-import
picker with `file_picker` and adds pre-read JSON/size guards. v1.0.2 adds schema v3
`owner_import_entries`, deterministic name + source-muscle-group mapping (with similarity matches
labelled), source muscle-group display per imported exercise, and remap from session detail and
Training -> Log -> Exercise mappings. See [PHASE5_EVIDENCE.md](PHASE5_EVIDENCE.md).

## Download and verify

Open <https://github.com/lyndon-bot/chakra/releases>:

```bash
# unstable review APK (profile mode, review-only INTERNET permission)
adb install -r zen-monkey-review-profile-<sha>.apk
sha256sum -c SHA256SUMS-<sha>.txt

# stable production APK (release mode, zero INTERNET)
adb install -r zen-monkey-production-vX.Y.Z.apk
sha256sum -c SHA256SUMS-vX.Y.Z.txt
```

**Review → production switch:** Android refuses to update a review-signed install with a
production-signed APK (`INSTALL_FAILED_UPDATE_INCOMPATIBLE`). This is expected: the two channels
use separate stable keys (D-37). To switch, uninstall the review-signed Zen Monkey app first, then
install the production APK. Uninstalling removes that app's local data, so use **Profile → Edit
profile & settings → Owner journal import** after installation to re-import the private journal
file (D-51). Do not disable signature verification. The same rule applies on a phone and on an
emulator; v1.0.0 was first installed on `emulator-5554` this way and the owner journal re-imported.
v1.0.1 then updated in place over v1.0.0 (same production key), preserving that local data.

**Updating from v1.0.1 to v1.0.2:** update in place (do not uninstall). After updating, re-run
**Owner journal import** with the same private JSON once. That stores per-exercise source muscle
groups and mappings for sessions imported by older builds, and rebuilds imported sets from the new
mappings; existing sessions, manual sets, and the append-only reward ledger are preserved. In
**Training -> Log**, an **Exercise mappings** button lists source labels with counts; **Remap**
updates every occurrence and rebuilds imported sets. The same controls are available in each
imported session. Similarity matches (255 of the owner's 957 exercise entries) are labelled
approximate and are remappable; session notes keep the original text. Undated entries remain
skipped by design.

For the review APK, create a local display name and 4–8 digit passcode in **Account** on first
launch. Use **Import local data file** to choose a local mapping JSON if the device does not already
have one; the review account and mapped preview stay only in on-device app support storage, and
clearing app data removes them. The review build makes no network calls for this flow.

## Handoff and failure rules

- A review handoff requires both a live emulator build (P-017) and a GitHub Release URL for the
  same commit (P-018); the GitHub artifact must be an **unstable pre-release**. The approved starter
  JSON is bundled and may be publicly downloaded; raw/imported profile data is not.
- If a review workflow fails, no review release exists for that revision; fix and push a new
  revision. Never hand off a failed-but-tagged revision.
- If a stable production tag run fails, fix `main` and create a new semver tag; never reuse a tag.
- A rerun for a commit/tag that already has a release is a no-op.
- Report the exact release URL, channel (pre-release vs stable production), branch/commit (or
  version tag), and which asset was verified in the handoff.
