# P5.6 — v1.1.0 release decision packet

**Superseded approval update (2026-12-31):** The owner explicitly selected **Production v1.1.0
on GitHub** and **Image + caption via the Android share sheet** after directing the Phase 7
follow-up features. The hold recommendation below was for the earlier 1.1.0+7 packet and is
superseded by that approval. The current release candidate is **1.1.0+11** (668 tests,
79,936,270 bytes); it was published as **v1.1.0** by production run `53061486010` with published
asset SHA-256 `1d850a6755040d121ca343b627b9dbf33b74d362462465ea88d95243fb1f2ed3`; see
[PHASE7_EVIDENCE.md](PHASE7_EVIDENCE.md) for final verification and known follow-ups.

**Original packet status (superseded above):** This 1.1.0+7 packet was awaiting explicit
owner/Approver decision and no tag/merge/push had been performed at the time it was written; the
owner later approved a production v1.1.0 release after the Phase 7 follow-up.
**Prepared:** 2026-12-31 (America/Mexico_City)
**Current local candidate:** `1.1.0+7` (`versionCode=7`), built from local commit `b6dc301`
(`feat: add visible credits and source notices (P5.4, 1.1.0+7)`).
**Artifact:** `build/app/outputs/flutter-apk/app-release.apk`, 79,355,217 bytes, SHA-256
`49fe27597d6c3bdd53e84c426f3b727c7e0bc9dd71d1f7f49e4a567f24faee7f`, production certificate
`3446dedd5f3af11a81338ead1713767a3f3302db1c374b3ee8f68b503e27eef0`.
**Evidence:** [PHASE6_EVIDENCE.md](PHASE6_EVIDENCE.md),
[PHASE5_EVIDENCE.md](PHASE5_EVIDENCE.md), [PLAN.md](PLAN.md), and [BUGS.md](agents/BUGS.md).

## Scope in the candidate

- Owner-imported sessions count toward workout analytics (D-53).
- Weight, optional body-fat %, self-rated muscle density (1–5), and derived lean mass (D-54).
- Cardio logging, points, and charts (D-55).
- Vetted direct YouTube tutorial links plus search fallback (D-56).
- Exercise positional guidance (D-57).
- Full paired-phone Bluetooth shared-workout room, verified across two paired emulators (D-58).
- Local encouragement, animated/interactive UI, and app icon (D-59).
- P5.2 production wiki-table seeding; Bluetooth scan-grant fix; proposed P5.3 28/35 visual-ID
  mapping (data-only, design review pending); P5.4 Profile → Sources & licenses with bilingual
  credits and source notices.

## Verification currently in hand

- `fvm flutter analyze` — clean.
- `fvm flutter test` — **655 tests passed**.
- APK audit — production signature verified; **zero `android.permission.INTERNET`**; scoped
  Bluetooth permissions as documented; no owner journal/database bundled.
- API 34 (Android 14) production-signed +7 installed in place; owner data preserved (103 logs,
  2,545 sets, 957 owner entries, 2,060 coins; schema v4; wiki counts intact); Profile → Sources
  & licenses, Spanish toggle, and the notice/license page verified.
- Paired API 34 + API 36 emulator Bluetooth room verified on the preceding +6 build: host/guest
  join, presence, cheer delivery, and live session presence sync. +7 changes credits/assets only;
  the room was not re-run on +7.
- API 36 (Android 16) P5.1 clean-AVD smoke was completed earlier on 1.1.0+4. The later +7 API 36
  install reached Home/Profile but that AVD produced repeated System UI / `system_server` ANRs, so
  +7 credits interaction and the Bluetooth room were not re-verified there.

## Open gates and known issues

| Gate / issue | State | Why it matters |
|---|---|---|
| Explicit owner/Approver approval for `v1.1.0` | **Required** | The standing rule forbids a tag/merge/release without it. |
| Merge to `main` + production tag flow | Not started | The production workflow publishes only for `v*` tags on `main` with matching pubspec version. |
| P5.4 legal review + native-Spanish review | Open (owner gate) | In-app credits/notices are visible and bilingual, but the legal text review and full Spanish localization are not self-approved. Remaining primary chrome is English-only. |
| P5.3 mapping design review/wiring | Open | The 28 mapped / 35 unresolved visual-ID map is data-only and not wired to highlighting. |
| Physical two-phone Bluetooth check | Recommended | Emulator pairing/transfer is verified; B-011 explicitly awaits a physical-phone owner check. |
| B-010 owner phone confirmation | Pending | v1.0.2 owner-import mapping/remap still awaits the owner's phone confirmation. |
| B-012 cold-start input ANR | In progress | One transient input-dispatch ANR occurred during a slow post-install API 34 cold start; no FATAL EXCEPTION and warm relaunches were responsive. API 36 system-process ANRs suggest emulator load, but startup needs phone confirmation or mitigation before release. |
| P1.6 remote branch protection | Open (admin) | Repository administration, not app code. |
| Full license-text inventory | Open | The app exposes package licenses + seven bundled source notices; final legal review of complete license texts remains open. |

## Recommended decision

- **Recommended:** hold the tag until (1) the owner/Approver supplies explicit release approval,
  (2) B-012 cold-start behavior is checked on a physical phone or mitigating startup work is
  accepted, and (3) legal/native-Spanish review of credits/notices is completed or explicitly
  accepted as a post-release follow-up. P5.3 design review/wiring can ship after v1.1.0 if the
  data-only proposal is accepted as non-user-visible.
- **Owner may instead:** approve the candidate as-is for an immediate v1.1.0 release, accepting the
  listed open gates in writing.

A simple approval should state: **"I approve v1.1.0 from the current candidate (commit/HASH,
versionCode 7) for merge to main and production tag/release."** If the owner wants B-012/legal
work first, the next candidate will be a new version code and a new decision packet.

## Release steps (execute only after explicit approval)

1. Re-run `fvm flutter analyze`, `fvm flutter test`, production APK build/audit, and verify the
   APK hash/certificate/no-INTERNET/no-owner-data checks.
2. Merge the approved candidate commit to `main` (the production workflow requires the tagged
   commit to be an ancestor of `origin/main`).
3. Create the production tag `v1.1.0` matching pubspec `versionName=1.1.0`; push `main` and the tag.
4. Let `.github/workflows/production-release.yml` build/sign/publish; verify the published asset
   hash, production certificate, release notes, and that no private data is present.
5. Update [RELEASES.md](RELEASES.md), [PLAN.md](PLAN.md), and release evidence with the published
   run/asset details.

No release commands have been run and no tag exists at the time of this packet.
