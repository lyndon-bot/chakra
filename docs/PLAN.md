# Execution Plan — Zen Monkey Wellness Simulator

**Plan version:** 3.31 (2027-01-01; v1.6.0 production release published — Home timeline/lazy revision, 3D accessories, loading v2 activation, Home shared-room button)
**Plan date:** 2026-12-31 (America/Mexico_City)
**Status:** Approved for Router handoff. **Phase 0 execution was authorized on 2026-12-29.** P0.1–P0.7
are complete; the Phase 0 checkpoint was signed off by the Approver on 2026-12-29. P0.8 is
complete. D-05–D-09 and D-22–D-49 are resolved; feature proposals are approved as F-011–F-019.
**The Phase 1 Approver checkpoint was signed off on 2026-12-30.** On that date the Approver
accepted the P1.9 schema v2 migration and the full P1.12 wiki dataset by instructing "merge and
continue": the P1.9 migration merge is `3f3fce4`, the P1.12 dataset merge is `9d3a18d`, the
acceptance UI merge is `ec72f17`, and the dataset acceptance states merge is `f6f2c89`. Schema v2
was accepted; **schema v5 is current** (F-027 set/rep timing; v4 body-composition columns; v3 owner-import mapping table; see
[SCHEMA.md](SCHEMA.md)). P1.12 review states are approved for 174 muscle claims, 2,691 exercise claims, and
120 term claims; citations remain `reviewed` (104 muscle, 106 exercise, 0 term); evidence grades
and caveats are unchanged (muscle E2/E3/E4 = 96/54/24; all exercise/term claims E4; no E1
exercise/term claims and no fabricated citations). **Phase 2 is implemented and merged to `develop`.** Wave A/C production features (P2.0–P2.8,
P2.10–P2.15), including the owner-authorized journal import (D-50), body/muscle-image search
(P2.15), goals, insights, workout structures, exercise/muscle wiki UI, avatar, economy/scoreboard,
milestones/quotes, and charts, are in the production app. The latest published signed review build is
`review-8b6e842` (full Phase 2 production-app preview). **The Phase 3 checkpoint (P3.6) was
accepted by the Approver on 2026-12-30** after review of the evidence and emulator build, with
direction to proceed to Phase 4. A post-sign-off regression, B-008 (Training → Library fixed
header hid exercise cards), was fixed in `c532f5a`; the analyzer is clean, 629 tests currently
pass, and the fix is installed on the emulator while preserving the owner's imported data.
**Phase 4 is complete:** `develop` was merged to `main` at `adef190`, tag `v1.0.0` was pushed, and
the production workflow published the stable release at
<https://github.com/lyndon-bot/chakra/releases/tag/v1.0.0> (run `52903572499`). See
[PHASE4_RELEASE_EVIDENCE.md](PHASE4_RELEASE_EVIDENCE.md). A follow-up owner-import crash on the
Approver's Pixel 8 after selecting the journal JSON was addressed in **v1.0.1** (commit
`3122e00`, main `7447c5c`, run `53012496776`):
<https://github.com/lyndon-bot/chakra/releases/tag/v1.0.1>. The production owner-import picker now
uses `file_picker` 13.6.3 with pre-read JSON/size guards; evidence is in
[PHASE5_EVIDENCE.md](PHASE5_EVIDENCE.md). The owner then confirmed import worked and directed
that imported exercises show their journal muscle groups, match every exercise, and be remappable
in the app. **v1.0.2** (commit `0cdbcb2`, main merge `5d661b8`, run `53025938682`):
<https://github.com/lyndon-bot/chakra/releases/tag/v1.0.2> adds schema v3
`owner_import_entries`, source muscle-group display, deterministic similarity matching for every
exercise, and in-app remapping from session detail and Training -> Log -> Exercise mappings;
source-group/remap decisions are D-52. **Phase 5 post-release hardening is implemented** (see
[PHASE5_PLAN.md](PHASE5_PLAN.md)). On 2026-12-31 the owner explicitly approved a **production
v1.1.0 GitHub release** after the Phase 7 follow-up. **Phase 6** (owner-directed expansion under
D-53–D-59), **P5.1/P5.2**, the proposed **P5.3** mapping, **P5.4** credits, and **Phase 7**
(offline workout-image sharing, interactive coverage image, broader motion, and seeded
data-driven monkey appearance) are published as **v1.1.0** (release commit `e5801c2`, workflow run `53061486010`, release URL
<https://github.com/lyndon-bot/chakra/releases/tag/v1.1.0>): analyzer clean, **668 tests** passed,
production-signed APK audited and installed on API 34 with owner data preserved (103 logs /
2,545 sets / 957 owner entries / 2,060 coins; wiki tables intact). Published APK: 79,936,270
bytes, SHA-256 `1d850a67…b1f2ed3`. P5.1 API 36 full smoke passed
on 1.1.0+4; P5.2 seeds 2,985 wiki claims; the paired Bluetooth room was verified end-to-end on
1.1.0+6 (physical two-phone confirmation still recommended). P5.3 is data-only (28 mapped /
35 explicitly unresolved, Design review pending). P5.4 and Phase 7 add Profile → Sources &
licenses with bilingual credits/notices and WhatsApp-ready local image sharing through Android's
share chooser; no link-preview embed host and no `INTERNET` permission were added.
See [PHASE7_EVIDENCE.md](PHASE7_EVIDENCE.md), [PHASE6_EVIDENCE.md](PHASE6_EVIDENCE.md),
[PHASE5_EVIDENCE.md](PHASE5_EVIDENCE.md), and [P56_RELEASE_DECISION.md](P56_RELEASE_DECISION.md).
Known follow-ups are not waived: P1.6 remote branch protection still needs a GitHub admin;
P1.8 quote legal/credit and Spanish localization review remain before F-006/commercial use;
P5.3 design review/wiring, B-010/B-011/B-012 device confirmations, and full legal/native-Spanish
review of the credits remain open. No owner profile/journal data is seeded into public
artifacts; public APKs remain data-free (D-51).

**v1.2.0 published (2027-01-01):** Owner approved and the production tag workflow published
[v1.2.0](https://github.com/lyndon-bot/chakra/releases/tag/v1.2.0) from main commit `ff7359d`
(run `53101086901`); artifact 83,948,554 bytes, SHA-256
`5c511bf791dcd45df5db53551a71a874b83f74a205752dd01c53a41b557b4038`, verified checksum and
production certificate. The published APK was installed on API 34 and owner data preserved
(103 logs / 2,545 sets / 957 owner entries / 2,060 coins / 62 quotes / schema 4). Post-release work
approved by the owner: F-034 read-only formula reference, F-027 schema v5 automatic timing, F-032
real-boot quote loading, and F-031 shared dual mode (B-011 reported passed).

**v1.2.1 published and bundled candidate in develop (2027-01-01):** The production tag workflow
published [v1.2.1](https://github.com/lyndon-bot/chakra/releases/tag/v1.2.1) from main commit
`efc2473` (run `53109029739`; 83,948,550 bytes, SHA-256
`fa50b22b4fef40e9432b83b53a3c39238011f38ca063379ac19fccf36924ddd6`; release notes corrected for
B-016). F-036's 3D visual passes were owner-approved, merged (merge `cc903a6`), production
how-to card and WebP idle optimization added (`73da7f8`); latest F-036 review candidate
`review-9d4bb2a`. The owner then chose to bundle F-036 with F-034/F-027/F-032/F-031 rather than
release F-036 alone (D-68), and answered the remaining F-027/F-031 design gates (D-69/D-70).
All four features are implemented and Tester-verified on develop: read-only formula reference,
real-boot quote loading view, schema v5 explicit Start/Mark set timing, and protocol-v2
consent-gated shared queue/latest-set room. Integrated analyzer is clean and the local full
suite passed **974 tests**; Tester verified B-018 malformed-input hardening at `dba899e` and
passes F-027/F-031/F-032/F-034/F-036. Device UAT and paired-emulator evidence are recorded in
[PHASE10_BUNDLE_EVIDENCE.md](PHASE10_BUNDLE_EVIDENCE.md). A fresh review pre-release from the
final reviewed commit is still required; no production tag/main push is authorized for this
bundle.

**v1.3.0 production release published (2027-01-01):** After T5 interaction animations
passed independent Tester re-review (analyzer clean; 995 tests), the owner directed
"merge and give me a deploy" and selected **Production v1.3.0 release** in the
deploy-channel confirmation. T5 is recorded as the owner-approved F-036
interactive-motion extension (no separate F-ID was requested), was merged to
`develop` as `56d6978`, and shipped in the full F-027/F-031/F-032/F-034/F-036 + T5
bundle. Production workflow run `53168022136` succeeded from main merge `cda8555`:
tag `v1.3.0`, artifact `zen-monkey-production-v1.3.0.apk`, 108,617,908 bytes,
SHA-256 `b43952ea5c02527243948ad5e7e5a5db174a64119e532e1c6d83cfa238140fc3`,
production certificate `3446dedd…eef0`, zero `INTERNET`. Evidence:
[PHASE12_V1_3_0_RELEASE_EVIDENCE.md](PHASE12_V1_3_0_RELEASE_EVIDENCE.md). Known
legal/device follow-ups are not waived.

**Shared body-map 2D revert (2027-01-01, post-v1.3.0):** The owner directed
"revert the 3d body to a 2d image across the application." The shared muscle
body maps (workout library/search, muscle-progress coverage, exercise detail,
and review maps) now render the accepted 2D SVG body/layer diagram. The 3D
body-atlas app assets are removed from packaging (render masters remain under
`art/renders/atlas/`); the 3D avatar and exercise-technique illustrations are
unchanged. Implemented on `fix/body-2d-map`; no patch/production release
approval is implied by this direction. See
[PHASE13_BODY_MAP_2D_REVERT.md](PHASE13_BODY_MAP_2D_REVERT.md).

**T6 motion/sound candidate (2027-01-01, post-v1.3.0, unreleased):** The owner
directed implementing the T6 animated launch, three ambient parallax layers,
loading-card shimmer, tab mist wipe, and offline sound library from the
companion branch. Implemented on `feature/t6-motion-sound` (stacked on
`fix/body-2d-map`): the 36-frame silent launch reveal, 24/72/72-frame ambient
layers, 24-frame shimmer, 12-frame wipe over the 300 ms tab crossfade, and 9
generated WAVs with a local Android SoundPool channel and manifest-driven event
map/gains/rate limits/silent-mode rules. Analyzer clean; 1013/1013 tests passed.
The owner subsequently authorized the production release in D-74; v1.4.0+19
was published on 2027-01-01 from main (tag `v1.4.0`, workflow run `53187277329`).
See [PHASE14_T6_MOTION_SOUND.md](PHASE14_T6_MOTION_SOUND.md) and
[PHASE15_V1_4_0_RELEASE_EVIDENCE.md](PHASE15_V1_4_0_RELEASE_EVIDENCE.md).

**Animation flicker hotfix (2027-01-01, D-75):** The owner reported that the
animations flicker and are not smooth and directed a production hotfix. Root
cause: every frame used a new keyed `Image`, remounting its state at each frame
and discarding gapless playback while the next frame decoded. The shared
`ZenFrameAnimation` and ambient-layer playback now keep a stable `Image` element,
prefetch four upcoming frames, and skip/build no ambient layers while their
ticker subtree is muted. Regression tests cover frame-element identity and
ambient-layer stability. Published v1.4.1+20 on 2027-01-01 (tag `v1.4.1`, workflow run
`53212701794`); no schema, permission, or data changes. See
[PHASE16_V1_4_1_ANIMATION_HOTFIX.md](PHASE16_V1_4_1_ANIMATION_HOTFIX.md).

**Navigation and tab rework (2027-01-01, D-76; shipped in v1.5.0):** The owner
directed a research-driven rework of the tabs and navigation with inspiration
from a list of UI component libraries. Research covered AffectUI, Devault,
HorizonX, EvilCharts, beUI, React Bits, and Magic UI (the brief’s eighth link
was truncated after “magi…”), plus Apple HIG tab-bar guidance, UXPin’s mobile
navigation patterns, and Oura’s separate-capture/account pattern. Implemented
on `feature/navigation-rework`: a four-destination floating dock (Home,
Training, Nutrition, Wellbeing) with a gliding pill, Profile as the top-bar
identity avatar, a separate quick-log bubble that opens a progressive bottom
sheet (Start workout / Log meal / Add water), and animated Training section
tabs. Existing T6 tab wipe/sound, zero-INTERNET/local-only constraints,
schema, and data flows are unchanged. Analyzer clean; full suite
1023/1023. The owner authorized the next production release in D-77; v1.5.0+21
was published on 2027-01-01 (tag `v1.5.0`, workflow run `53221719366`;
release asset SHA-256 `7be71f5d…8352`). See [NAVIGATION_REWORK.md](NAVIGATION_REWORK.md)
and [PHASE17_V1_5_0_RELEASE_EVIDENCE.md](PHASE17_V1_5_0_RELEASE_EVIDENCE.md).

**Home timeline/lazy revision and 3D accessories (2027-01-01, D-78; shipped in v1.6.0):** The owner asked to fix the tab transition, lazy-load components with animation, research and redesign the Home previews as last-5 timelines, and render monkey accessories in 3D. Implemented on `feature/home-timeline-revision`: a lazy `ZenTabStack` with an outgoing+incoming crossfade for top-level and Training tabs, lazy sliver Home sections with retained state and one reveal, a Recent Ledger/Logs hub with live ledger and lazy logs, 30-day local log aggregation with a full Recent logs page, latest-five timeline previews with explicit show-all toggles on the ledger and workout Session log, and shaded 3D accessory layers tinted per seed. No schema, permission, network, or dependency changes. Analyzer clean; full suite 1032/1032 at the review gate. Shipped in v1.6.0 (D-81). See [HOME_TIMELINE_REVISION.md](HOME_TIMELINE_REVISION.md).

**Loading-loop v2 activation (2027-01-01, D-79/D-81; shipped in v1.6.0):** The owner forwarded the consolidated 3D Visual & Motion Package handoff from `feature/3d-visual-passes` (loading commit `ca5183b`), then selected **Enable loading v2 by default** for the production release. Audit: T1/T2/T4/T5/T6 and the sound library were already integrated/shipped; T3 body atlas remains reverted under D-72. Loading loop v2 shipped in v1.6.0 under the F-036 interactive-motion extension; v1 remains packaged and selectable with `ZEN_LOADING_V2=false`. No schema, permission, network, or dependency change. See [PHASE18_LOADING_V2_REVIEW.md](PHASE18_LOADING_V2_REVIEW.md).

**Home shared exercise room button (2027-01-01, D-80; shipped in v1.6.0):** The owner asked to add the shared exercise room as its own button. Added a dedicated full-width **Shared exercise room** secondary action in the Home Today hero (`home.quick.shared-room`), wired through `AppShell` to the existing F-031 Bluetooth shared room. Training > Log's Shared workout entry remains available. One new Home-to-room navigation test; no schema, permission, network, or dependency change. Shipped in v1.6.0 (D-81). See [DESIGN.md](DESIGN.md) §4.10.

**v1.6.0 production release (2027-01-01, D-81; published):** The owner directed “publish release” and, in the release-scope confirmation, selected **Enable loading v2 by default**. Version/build 1.6.0+22 shipped with D-78 Home timeline/lazy revision and 3D accessories, D-79 loading v2 under F-036, D-80 Home Shared exercise room button, and all previously shipped v1.5.0 and earlier behavior. No schema, account, permission, network, or dependency changes; production retains zero `INTERNET`. **Outcome:** merged to main at `823d079`, tag `v1.6.0`, develop fast-forwarded; production workflow run `53241488678` succeeded; published APK `zen-monkey-production-v1.6.0.apk`, 153,362,346 bytes, SHA-256 `b5131364…65d9`; main/develop CI succeeded. Evidence: [PHASE19_V1_6_0_RELEASE_EVIDENCE.md](PHASE19_V1_6_0_RELEASE_EVIDENCE.md).

**Phase 8B batch 3 (2027-01-01, local candidate 1.2.0+15, not released):** Implemented F-022
opt-in local daily-wisdom reminders: off by default, 08:00 device-local, 60-day inexact schedule,
local quote content with attribution/license/P1.8 gate + generic fallback, permission requested
only on opt-in, settings toggle, no network/exact alarms. Tester initially blocked on the plugin
boot receiver replaying missed one-shot alarms (B-013); the boot receiver and
`RECEIVE_BOOT_COMPLETED` were removed, and preference failure handling was hardened (B-014).
Follow-up Tester verdict **done** (39 targeted/894 full tests, analyzer clean). Remaining gates:
P1.8 legal/credits/ES review, actual device permission/delivery/reboot QA, timezone-change and
profile-UTC residuals; F-034 read-only explain mode still awaits exact-field/formula approval;
deferred F-027/F-031/F-032 remain. F-035 consistency audit is recorded in
[CROSS_MODULE_CONSISTENCY.md](CROSS_MODULE_CONSISTENCY.md). No release/tag/main push.

**Phase 8B batch 2 (2026-12-31, local candidate 1.2.0+14, not released):** Implemented F-025
previous-performance autofill and recent-exercise suggestions, F-026 in-memory quick workout
planner/executor, F-028 neutral non-medical training-load check (read-only M-WRK-04 five-week
prefix selector, 1.25× threshold, imported labels, Progress → Workouts card), and F-030 manual
pause/stop (per-set stopwatch, independent rest pause/dismiss, session pause banner, cardio
stopwatch) with no schema, new dependency, or permission change. Tester found a misleading cardio
stopwatch hint and F-030 integration test gaps; both were fixed, after which the Tester gave a
**done** code/feature verdict for F-025/F-026/F-028/F-030. Analyzer clean; **855 tests passed**;
production-signed local APK 82,243,644 bytes, SHA-256 `5a45c134…5e0ec129`, zero `INTERNET`;
installed/cold-launched on API 34 with owner data intact (103 logs / 2,545 sets / 957 owner
entries / 2,060 coins / 62 quotes / schema v4). F-028's exact threshold/surface and legal/ES copy
still require owner/legal review; F-022 notifications, F-034 read-only explain mode, and F-035
consistency remain pending, and F-027/F-031/F-032 stay deferred. See
[PHASE8B_BATCH2_EVIDENCE.md](PHASE8B_BATCH2_EVIDENCE.md).

**Phase 8B first batch (2026-12-31, local candidate 1.2.0+13, not released):** The owner approved
the safe-first feature sequence and scoped decisions (local-only daily-wisdom notifications; local
plate-color meal scan; neutral non-medical training-load caution; shared dual mode deferred until
B-011). This batch implements F-020/F-021 (central haptics/system-sound feedback with persisted
Preferences toggles, logged-confirmation overlay, ledger-only points/balance reveal from explicit
saves), F-023 (Data Analyst-contracted muscle-group volume/set decomposition of M-WRK-04 with a
fourth Progress tab and engine wiring from both Home entry points), F-029 (on-device local
plate-color suggestion sheet with no photo storage/network/permissions and a MealEditor button),
and F-033 (four-page accessible first-use tutorial auto-shown after profile creation with Settings
replay). Tester review found and the Router fixed two issues (Home quick-progress engine omission;
logged/reward notification ordering/queue behavior), with regression tests; the Tester gave the
first batch a final **done** sign-off. Local preferences use
`shared_preferences` only (no `INTERNET`, no new permissions). No schema change. Remaining
safe-first features (F-022/F-025/F-026/F-028/F-030/F-035) and deferred gates
(F-027/F-031/F-032/F-034) are pending; **no release/tag/main push is authorized by this work.**
See [PHASE8_PLAN.md](PHASE8_PLAN.md).

**Phase 8A (2026-12-31, local candidate 1.2.0+12, not released):** The owner reviewed v1.1.0 and
requested the modern facelift, visible quote/progress surfaces, a dedicated timer-driven workout
mode, and a further feature wave. Phase 8A implements D-61: duplicate shell navigation removed,
animated state-preserving tabs, modern cards/typography, a Home Today hero + daily reflection +
workout momentum, a quote library, a Workouts progress tab with weekly charts, and an Immersive Gym
Mode (elapsed timer, pause/resume, auto rest timer, finish-stored duration, discard-safe back)
whose durations flow into the local share card. Analyzer clean; **677 tests passed**; Tester review
verdict **review**; production-signed local APK 80,544,034 bytes, SHA-256
`ff7f427c…b2ce28`, zero `INTERNET`, installed on API 34 with owner data verified (103 logs / 2,545
sets / 957 owner entries / 2,060 coins). No new tag/main push/release. The Planner and Design
subagents produced the Phase 8B proposal (F-020–F-035) and the owner decision list in
[PHASE8_PLAN.md](PHASE8_PLAN.md); high-risk items (local notifications/permission, meal-photo
model, injury-risk warnings, shared dual logging, schema timing) are gated on explicit owner
decisions. See also [PHASE8_EVIDENCE.md](PHASE8_EVIDENCE.md).

**Accepted Phase 1 deliverables (through 2026-12-30):** P1.0 scaffold and P1.1–P1.3 design
foundation merged to `develop`; P1.6 CI/PR template and P1.11 contract merged to `develop`; P1.13
visual system merged as `5fe0063`; the exercise-detail extension merged as `725938e`; its
how-to/monkey/economy follow-up merged as `cc1ae30`; P1.10 analytics contract merged as
`ed980e7`; P1.4 schema merged as `cd47a5d` (release `review-5a69780`); P1.8 quote library merged
as `70959af` (release `review-c8a1305`); P1.5 repository interfaces, P1.7 aggregate baseline
report, and P1.9 D-06/D-08 decisions merged as `cc4f519` (release `review-97a4d6d`); P1.9 schema
v2 and P1.12 dataset as recorded above. D-06/D-08/D-47/D-48/D-49 are confirmed. See
[PHASE1_CHECKPOINT.md](PHASE1_CHECKPOINT.md) for the acceptance record and outstanding gates.

**Review-only / release boundary:** the `review/phase1-ci-wiki` line carries the D-35 review-only
local account/profile preview with local JSON import (D-38); D-39 approves the mapped JSON as the
public bundled starter. D-36/D-37 define unstable review pre-releases and stable production
releases separately. The review build shows its branch and commit; production F-014 remains
inactive, and the raw PDF and imported profiles remain local-only.

**Repository:** `lyndon-bot/chakra`  
**Product:** Zen Monkey Wellness Simulator  
**Canonical inputs:** [SPEC.md](SPEC.md), [ANALYTICS.md](ANALYTICS.md), [SCORING.md](SCORING.md), [SCHEMA.md](SCHEMA.md), [QUOTES.md](QUOTES.md), [ECONOMY.md](ECONOMY.md), [EXERCISE_WIKI.md](EXERCISE_WIKI.md), [MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md), [MUSCLE_EVIDENCE.md](MUSCLE_EVIDENCE.md), [ATTRIBUTIONS.md](ATTRIBUTIONS.md), [ENV.md](ENV.md), [RISK.md](RISK.md), [PROFILE_EXTRACT.md](PROFILE_EXTRACT.md), [agents/README.md](agents/README.md)

---

## 1. Approver decisions recorded 2026-12-29

| Decision | Confirmed choice |
|---|---|
| Emulation path | **WSL2-native KVM** |
| Flutter install | **FVM 4.4.1 + Flutter 3.41.9** (Dart 3.11.5) |
| Agent files location | **`docs/agents/`** |
| Session-log cap | **50 entries**, FIFO; Key Learnings never roll over |
| GitHub repository | **Existing `lyndon-bot/chakra`**; product name remains Zen Monkey |
| Phase 0 gates | **Fail-fast at P0.2 KVM access**; formal Approver checkpoint after **P0.7 + P0.8** |
| Authorization scope | **Plan approved for handoff; Phase 0 authorized separately on 2026-12-29.** No Phase 1/2 work before the P0.7+P0.8 checkpoint. |
| Profile PDF handling | **Raw PDF local and gitignored**; only aggregate findings may enter tracked docs; `/private/` is ignored |

P0.8 (initializing this documentation tree) is complete. P0.1–P0.7 are complete: KVM, SDK, JDK 17,
FVM/Flutter, WSL VS Code extensions, the booted API 34 AVD, and the smoke launch/hot reload are
verified. The formal Phase 0 checkpoint was **signed off by the Approver on 2026-12-29**; Phase 1
is authorized.

Planning iteration 2 (same date) added a **Data Analyst** role, [ANALYTICS.md](ANALYTICS.md), and
proposed analytics/citation features PF-005–PF-009. The Approver confirmed the role's authority,
in-app target, provenance/no-causal approach, baselines, full metric set (including strength
volume and nutrition quality), inline surfaces, local navigation/screen events, schema additions,
and Data Analyst ownership of P1.7. Phase 0 was not authorized at that iteration; it was authorized
later on 2026-12-29 after the D-31/D-32/D-05/D-09 answers.

Planning iteration 3 (same date) added the **Exercise Scientist** role, the local Exercise Science
Wiki/taxonomy/evidence system ([EXERCISE_WIKI.md](EXERCISE_WIKI.md)), and proposed features
PF-007–PF-009. Exercise Scientist owns wiki/taxonomy/evidence/hotlink content; Data Analyst owns
user analytics; Design owns visuals; Infra owns schema; Coder owns UI/logic. The Approver then
confirmed D-22–D-30: all 897 reference exercises plus 24 groups/63 canonical muscle regions; claim-level E1–E4
veracity; one peer-reviewed + one institutional educational source per claim with explicit browser
hand-off; equipment-family colors with labels/icons and broad equipment families/subtypes;
straight sets/supersets/circuits with sets/reps/load/RPE (training load shown, body weight
trend-only); English + Spanish; curated term-ID/alias hotlinks with local sheets/search; opt-in
local UI events; and Exercise Scientist content/rubric ownership with Coder implementation.

### 1.1 Technical corrections carried into this plan

The Approver approved the plan with the following necessary corrections to the handoff:

- Flutter 3.41.9's template defaults to **compileSdk 36, targetSdk 36, minSdk 24, AGP 8.11.1,
  Gradle 8.14**. It requires **Android platform 36** and **build-tools 35.0.0**, not platform 34 /
  build-tools 34.0.0. The emulator remains the specified **Pixel_8_API_34** AVD. See D-02.
- The actual emulator acceleration check moves to P0.3 (where the emulator package is installed);
  P0.2's fail-fast signal is that `/dev/kvm` is read/write for the user.
- FVM 4's VS Code integration uses `dart.flutterSdkPath`; the handoff's `flutter.sdkPath` key does
  not exist.
- The current WSL has 31 GiB / 16 CPUs. This plan stages only `nestedVirtualization=true` in
  `.wslconfig`; it does not cut current memory/CPU to the handoff sample's 8 GiB / 4 CPUs. See D-01.
- Shell exports from the handoff are corrected so the PATH variables actually interpolate.
- The repository uses the existing `chakra` remote, not a new `zen-monkey-health` repository.
- The raw personal `Workout.pdf` is not committed.

### 1.2 Phase 1 checkpoint and Phase 2 authorization (2026-12-30)

The Approver reviewed the Phase 1 line on 2026-12-30 and accepted the P1.9 schema v2 migration
and the full P1.12 wiki dataset by instructing "merge and continue". The P1.9 migration merged as
`3f3fce4` and the P1.12 dataset merged as `9d3a18d`; the accepted review-UI labels merged as
`ec72f17` and the P1.12 dataset acceptance states merged as `f6f2c89`. The **Phase 1 Approver
checkpoint is signed off on 2026-12-30**, and **Phase 2 is authorized**. This does not close the
outstanding P1.6 remote branch-protection gate, the P1.8 legal/credit and Spanish localization
gates, or the P2.12 runtime search/hotlink UI and production-seeding work. The latest signed review
build remains `review-0104c92` (prior review candidate); the next signed review build is pending
publication. Initial Wave A dispatch is P2.0 (`feature/profile-onboarding`) and P2.10
(`feature/analytics-engine`); P2.1–P2.3 are Wave A follow-ups after the shell baseline. All Phase 2
branches remain unmerged until the Phase 3 checkpoint. See
[PHASE1_CHECKPOINT.md](PHASE1_CHECKPOINT.md).

---

## 2. Operating rules

1. **No feature work before the Phase 0 checkpoint is signed off.** P0.1–P0.7 only.
2. **No Phase 2 work before the Phase 1 checkpoint** (signed off 2026-12-30; Phase 2 is now
   authorized). Design, schema, scoring rules, and feature proposals must be approved first.
3. **No Phase 2 feature PR merges to `develop` before the Phase 3 test checkpoint.** Tests may run
   on an integration/test branch; see §7.
4. **No release/tag before P4.2 and P4.3.** `main` is release-only and Approver-controlled.
5. Every change references **`Feature: F-###`** or **`Bug: B-###`**. Until a proposed feature is
   approved and numbered, it cannot be used as a production-code reference.
6. Core Principles P-001..P-004 are immutable. No raw health data in Git, except the Approver-approved public starter mapping in D-39. No network permission.
7. Every worker reads the startup context in §4 and returns the structured report in §5.
8. The Router (Planner) dispatches only tasks whose dependencies are complete and whose gate is open.
9. Any newly discovered defect gets a `B-###` entry before a fix is claimed "done".
10. Sign-off authority: Tester or Approver verifies bugs; Tester or Approver signs off features;
    only the Approver signs checkpoints and merges to protected branches.
11. Analytics is read-only and local. Every aggregate/trend/improvement must carry its metric,
    window, baseline, coverage, and contributing action references; it must not create a second
    scoring source, claim causation, or give medical advice (P-011–P-013). Explicit health logs,
    goals, and economy actions are the primary inputs; local navigation/screen events are allowed
    only under the D-19/D-24 policy, without network, content/notes, or third-party tracking
    (P-014).
12. The exercise wiki/taxonomy must be local, localized, citation-backed, and readable offline.
    Semantic colors must always be paired with labels/icons/shapes; hotlinks are curated, and
    veracity is claim-level evidence grading, never a medical clearance (P-015/P-016).

---

## 3. Roles

| Role | Accountable for |
|---|---|
| **Planner / Router** | Task graph, dispatch packets, dependency/gate enforcement, risk register, decision log, protocol integrity |
| **Design** | Avatar layers and 5-stage visual mockups, muscle-map naming plan, color/Zen visual language, quote library curation and tone, insight-card anatomy |
| **Data Analyst** | Metric/aggregation definitions, local trends/improvement, coverage/data quality, action provenance, analytics engine and tests, local UI-event contract (D-24), first-profile normalization/baseline trend report; consumes canonical taxonomy from Exercise Scientist |
| **Exercise Scientist** | Local localized exercise/muscle wiki, equipment and body-area taxonomy, compound/isolation classes, set/rep/load and superset/circuit semantics, evidence/veracity rubric and citations, curated hotlink terms; no medical advice |
| **Infrastructure** | WSL/Android/Flutter environment, FVM, Drift schema and migrations, repository interfaces, GitHub/CI, dependency locking |
| **Coder** | Flutter app shell, modules, state/data access, avatar rendering, charts, tests-for-code, APK builds |
| **Tester** | Test plan, unit/widget/integration/DB/boundary suites, coverage evidence, manifest/network audit, defect reports |
| **Approver** | Decisions, gate sign-offs, feature-proposal approval, merges, release tag |

---

## 4. Agent handoff contract

Every dispatch packet contains:

- Task ID, owner, dependencies, branch/worktree, and gate state.
- One or more `F-###`/`B-###` references.
- Deliverables, acceptance criteria, and verification commands.
- Any blocking decision `D-##` that must be closed first.
- The return format in §5.

Every worker return uses:

```text
Feature: F-###
Status: pending | in_progress | review | done
What I did:
Files changed:
Tests run:
Mistake/Blocker: [reference B-### if any]
Lesson:
```

The worker then follows the end-of-session update order in [agents/README.md](agents/README.md).
P0.8 is already satisfied; workers must preserve the protocol tree.

---

## 5. Task graph

The task graph is authoritative for sequencing. A compact Router queue is in
[EXECUTION_ORDER.md](EXECUTION_ORDER.md). The full original product requirements are in
[SPEC.md](SPEC.md).

### Phase 0 — Environment Gate (blocker)

| ID | Owner | Depends on | Deliverable | Verification / gate |
|---|---|---|---|---|
| **P0.1** | Infra + Approver (host side) | — | `.wslconfig` staged with `nestedVirtualization=true`; resource decision D-01 recorded | Windows-side file content verified; no restart yet |
| **P0.2** | Infra + Approver | P0.1 | Base packages, QEMU/runtime libs, user added to `kvm`, **HOST-1** batched WSL restart | `id -nG` includes `kvm`; `/dev/kvm` read/write. **Fail-fast gate.** |
| **P0.3** | Infra | P0.2 | OpenJDK 17; commandline-tools 24.0; platform-tools 37.0.3; platform android-36; build-tools 35.0.0; emulator 37.3.10; API 34 image; licenses | `java -version` = 17.x; `sdkmanager --list_installed`; `emulator -accel-check` reports KVM usable |
| **P0.4** | Infra | P0.3 | FVM 4.4.1; Flutter 3.41.9 / Dart 3.11.5 cached; SDK/JDK configured | `fvm --version`; `fvm list`; `fvm spawn 3.41.9 doctor -v` shows Flutter ✓ and Android toolchain ✓ |
| **P0.5** | Infra | P0.4 | Dart/Flutter extensions installed on the WSL remote; FVM SDK path recognized in VS Code | `Flutter: Run Flutter Doctor` from WSL; `dart.flutterSdkPath` resolves to the FVM SDK |
| **P0.6** | Infra | P0.2, P0.3 | `Pixel_8_API_34` AVD created and booted | `adb devices` shows `emulator-5554 device`; `sys.boot_completed=1` |
| **P0.7** | Coder | P0.4, P0.5, P0.6 | Scratch smoke app launches and hot reloads on the emulator | App launch + hot reload evidence; scratch project is outside the repo |
| **P0.8** | Planner | — | Complete `docs/agents/` memory/protocol tree and planning docs | All required files exist; **done** |

**Formal Approver checkpoint:** after P0.7 + P0.8. No feature work before sign-off.  
**Automatic stop:** if P0.2 KVM access fails after HOST-1, or P0.3's emulator acceleration check
fails, stop and escalate. Activate the fallback in ENV.md §5 only with Approver approval.

### Phase 1 — Design, Data, and Scaffold

Phase 1 branches may merge to `develop` incrementally once reviewed and approved. The Phase 1
checkpoint below was signed off on 2026-12-30; Phase 2 is authorized under §5, with all Phase 2
branches still unmerged until the Phase 3 checkpoint.

| ID | Owner | Depends on | Reference | Deliverable |
|---|---|---|---|---|
| **P1.0** | Infra | P0.7; D-03 | F-009 | Production Flutter app scaffold at repo root: Android-only project, `.fvmrc` committing Flutter 3.41.9, app `.gitignore`, tracked `pubspec.lock`, no `INTERNET` in the release/main manifest (D-34 allows debug/profile tooling permission) |
| **P1.1** | Design | P0.7 | F-001, F-010 | Monkey avatar 5-stage mockups and dimension-mapping document |
| **P1.2** | Design; Exercise Scientist review | P0.7 | F-001 | Muscle-map layering plan with stable SVG IDs (match `flutter_body_atlas` IDs where used), anatomical/colloquial name alignment, and license attribution |
| **P1.3** | Design | P0.7 | F-001, F-003 | Color system and Zen visual language; no-calorie/no-weight-decimal display rules, including insight-card anatomy |
| **P1.6** | Infra | P1.0 | F-009 | GitHub `develop`/branch-protection/PR-template setup and CI (`flutter analyze` + `flutter test`) pinned to Flutter 3.41.9 and JDK 17 |
| **P1.11** | Exercise Scientist; Design/Infra review | P1.2; D-22, D-23, D-25–D-30, D-33 resolved | F-017 (PF-007) | Finalize [EXERCISE_WIKI.md](EXERCISE_WIKI.md) v1.0 with normative [MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md): exercise/muscle/equipment taxonomy, body areas, compound/isolation vs superset/circuit semantics, set/rep/load model, claim-level veracity rubric, citation standard, localization and hotlink-term contract, schema requirements |
| **P1.12** | Exercise Scientist + Design | P1.11; D-22/D-23; D-31–D-33 resolved | F-017 (PF-007) | Full v1.0 bilingual (EN/ES) wiki dataset covering all **897 reference exercises**, 24 groups, and 63 canonical muscle/region entries: anatomical + colloquial names, readable summaries, equipment variants, body areas, classes, claim-level evidence grades/citations, attribution/review dates; [MUSCLE_TAXONOMY.md](MUSCLE_TAXONOMY.md) IDs and [MUSCLE_EVIDENCE.md](MUSCLE_EVIDENCE.md) appendix |
| **P1.13** | Design; Exercise Scientist review | P1.3, P1.11 | F-018 (PF-008) | Exercise taxonomy/wiki visual system in `docs/DESIGN.md`: equipment/class/body-area/format/evidence colors with labels/icons/shapes, wiki card/hotlink styling, accessibility and conflict checks against food/avatar colors |
| **P1.10** | Data Analyst; Infra/Design review | P1.11; D-13–D-20 and D-24 resolved | [ANALYTICS.md](ANALYTICS.md) | Finalize analytics contract v1.0: metrics, action + local-UI-event model, window/baseline/coverage rules, insight object, canonical taxonomy consumption, D-21 schema requirements, approved v1.0 metrics |
| **P1.4** | Infra | P1.0, P1.10, P1.11; D-21 confirmed | F-008 | Drift schema DDL + migrations incorporating analytics fields, exercise wiki/equipment/evidence/terms, workout blocks/sets/load, and usage events; `docs/SCHEMA.md`; data-layer test skeleton |
| **P1.5** | Infra | P1.4, P1.10, P1.11 | F-008, F-009 | Repository interfaces aligned with schema, Design data needs, analytics contract, and Exercise Scientist taxonomy |
| **P1.7** | Data Analyst; Design review | P1.2, P1.4, P1.11; D-09 | Approver request; aggregate-only, no runtime import (D-09) | Local workout-history analysis spike: reconcile the dated sessions (latest review pass: 85; preliminary note: 84), flag ambiguity, map to canonical exercises/24 muscle groups, and produce an aggregate-only local baseline trend report (monthly frequency, category/muscle coverage, cardio composition, weight direction only) with provenance/confidence; do **not** produce a runtime import seed or enable F-014 |
| **P1.8** | Design | P1.3 | F-006 | 50–80 local quotes with source, 1–2 sentence commentary, translation/license provenance, and tone review |
| **P1.9** | Design + Infra; Data Analyst consult; Approver decision | P1.1, P1.3, P1.7, P1.10, P1.11 | Cross-cutting | Close scoring/avatar/economy/goal decisions D-06–D-08; record formulas, thresholds, unknown-data behavior, and edge-case rules in DESIGN/SCHEMA notes using canonical taxonomy |

> P1.11 is listed before P1.10 because analytics must consume the Exercise Scientist's canonical
> taxonomy. P1.4 consumes both P1.10 and P1.11. The ID order is not the execution order.

**Formal Approver checkpoint after P1.1–P1.13 — signed off 2026-12-30.** The requirements below
were reviewed and accepted; outstanding gates are tracked in
[PHASE1_CHECKPOINT.md](PHASE1_CHECKPOINT.md) and do not authorize production seeding or a stable
release. Required before Phase 2:
- Design mockups, layer IDs, color system, exercise taxonomy visual system, and insight-card
  anatomy approved.
- Schema DDL, migration plan, and repository interfaces approved, including analytics fields,
  D-21 additions, exercise-wiki/evidence tables, workout blocks/sets/load, and UI-event storage.
- Analytics contract ([ANALYTICS.md](ANALYTICS.md)) approved; D-13–D-21 and D-24 resolved.
- Exercise wiki/taxonomy/evidence contract and full 897-exercise dataset approved; D-22/D-23,
  D-25–D-32 resolved; EN/ES content, anatomical + colloquial names, readable summaries,
  equipment/body-area mappings, evidence grades, and verified citations present for every displayed
  entity.
- Quote library and tone approved.
- D-05, D-06, D-07, D-08, D-24 resolved; F-011–F-019 approved (F-014 inactive per D-09); deferred
  Phase 2 tasks removed from the queue.
- App ID (D-03), target SDK (D-02), and CI configuration confirmed.
- No open blocker bug.

### Phase 2 — Core Implementation

Phase 2 was authorized on 2026-12-30. All Phase 2 branches start from `develop`. They are not
merged to `develop` until the Phase 3 checkpoint; Tester may build a separate integration branch
to run the combined suites. Initial Wave A dispatch is recorded as **P2.0**
(`feature/profile-onboarding`) and **P2.10** (`feature/analytics-engine`); **P2.1–P2.3** are Wave A
follow-ups after the shell baseline. Every Phase 2 branch remains unmerged until Phase 3.

| ID | Owner | Depends on | Feature | Branch | Deliverable |
|---|---|---|---|---|---|
| **P2.0** | Coder | P1.5, P1.9; F-012 approved | F-012 | `feature/profile-onboarding` | App shell, navigation, onboarding, local profile/settings/targets |
| **P2.1** | Coder | P1.5, P1.9, P1.11, P1.12 | F-002 | `feature/workout-module` | Exercise library + custom plans + workout logging + muscle mapping using the canonical Exercise Scientist taxonomy |
| **P2.2** | Coder | P1.5, P1.9 | F-003 | `feature/nutrition-module` | Meal color logging + diversity/processing score |
| **P2.3** | Coder | P1.5, P1.9; F-011 approved | F-004 + F-011 | `feature/sleep-water` | Sleep/recovery model and one-tap hydration |
| **P2.4** | Coder | P1.1, P1.2, P1.5, P1.9, P1.11 | F-001 | `feature/monkey-avatar` | Layered monkey avatar driven by derived state and canonical muscle-group IDs |
| **P2.5** | Coder | P1.5, P1.9 | F-005 | `feature/economy-scoreboard` | Append-only Zen Coin ledger, rewards/spending, scoreboard |
| **P2.6** | Coder | P1.5, P1.8, P1.9 | F-006 | `feature/milestones-quotes` | Milestone triggers and Zen Awakening quote cards |
| **P2.7** | Coder | P1.5, P1.9, P1.11 | F-007 | `feature/charts` | Heatmap, radar, trend charts via `fl_chart`; muscle heatmap uses canonical taxonomy/body areas |
| **P2.8** | Coder | P1.5, P1.9, P2.7; F-013 approved | F-013 | `feature/goals` | Goal definitions, progress views, weekly/monthly summaries |
| **P2.9** | — | — | — | — | **Deferred by D-09:** do not dispatch general F-014/runtime import; P1.7 is aggregate-only. **Exception:** the owner-authorized P2.14 import is authorized under D-50 |
| **P2.10** | Data Analyst | P1.5, P1.10, P1.11; F-015 approved | F-015 | `feature/analytics-engine` | Deterministic local analytics engine: metric registry, window/baseline comparisons, coverage, action + local-UI-event provenance, canonical taxonomy IDs, no side effects; unit/query tests |
| **P2.11** | Coder | P1.10, P2.0, P2.7, P2.10; F-016 approved | F-016 | `feature/insights-ui` | Inline localized insight cards + weekly recap; metric, window, current vs baseline, coverage, tappable source actions; no causal/medical language |
| **P2.12** | Coder | P1.11, P1.12, P1.13, P2.1, P2.7; F-018 approved | F-018 | `feature/exercise-wiki` | Exercise/muscle wiki sheets, curated term hotlinks, equipment/body-area/compound/isolation/evidence badges, filters, citations/attribution/review dates; color+label accessible; local-only |
| **P2.13** | Coder | P1.4, P1.11, P2.1; F-019 approved | F-019 | `feature/workout-structures` | Straight sets, supersets, and circuits with target/actual sets, reps, load/unit, RPE, and validation; exercise class and block format remain distinct |
| **P2.14** | Coder | P2.0, P2.1, P2.5, P1.12; F-014 reactivated by D-50 | F-014 | `feature/owner-journal-import` | Owner-authorized local journal import UI + idempotent import/reward path; D-50 exception is scoped to this explicit owner import path |
| **P2.15** | Coder | P1.12, P1.13, P2.1, P2.7; F-018 extension approved by owner clarification | F-018 (extension) | `feature/body-image-search` | Offline tap-a-body/muscle-image exercise filtering using canonical 24-group IDs and approved group-level body assets; target-only default with explicit supporting mode; affected-area body map in exercise detail; no network, camera, photo recognition, ML, or new taxonomy IDs |
**Cross-cutting rule for P2.1–P2.3 and P2.5:** preserve stable source-row IDs and timestamps.
Local navigation/screen events are allowed only under the approved D-19/D-24 policy; they must be
local, minimal (screen ID/time; no notes/inputs), off by default with opt-in control, and never replace source
records. P2.10 derives from explicit actions and approved local UI events. P2.7/P2.11/P2.12 may
render values provided by the P1.5/P1.10 analytics contract; they must not recreate metric formulas
inside chart widgets. Exercise taxonomy/equipment/body-area/class/evidence IDs come only from the
Exercise Scientist (P1.11/P1.12); P2.12/P2.13 consume those IDs and P1.13's visual tokens rather
than inventing colors or labels. If a contract surface is not yet merged during Phase 2, use a test
adapter and verify the integrated path in Phase 3.

**Deferred unless the Approver expands scope:** Health Connect integration (D-10), cloud backup,
iOS, web, calorie counting, weight decimals, remote/LLM-generated narrative insights, causal or
prescriptive claims, labeled association statistics, external/cloud analytics, and any third-party
tracking. Local navigation/screen events are **not** deferred; they are included under D-19/D-24.
See SPEC.md for non-goals.

### Phase 3 — Testing Gate

| ID | Owner | Depends on | Deliverable |
|---|---|---|---|
| **P3.0** | Tester | Phase 2 branches available | `docs/TEST_PLAN.md` covering scope, fixtures, coverage method, citation/evidence validation, wiki/hotlink checks, color+label accessibility, workout-block checks, local UI-event privacy checks, and device matrix |
| **P3.1** | Tester | P2.2, P2.3, P2.5, P2.6, P2.8, P2.10, P2.13 | Unit suite for Zen Coin, milestones, recovery, color diversity, goals, avatar derivation, analytics aggregation/window/coverage/provenance, and workout-block/set/rep/load validation; ≥70% core-logic line coverage |
| **P3.2** | Tester | P1.4, P2.0–P2.3, P2.10, P2.13 | Drift in-memory CRUD/migration, exercise-wiki/equipment/evidence tables, workout blocks, usage events, analytics query reconciliation, and action/context-reference joins |
| **P3.3** | Tester | P2.0–P2.5, P2.8, P2.11, P2.12, P2.13 | Widget tests for logging flows, scoreboard, insight cards, coverage/unknown states, contributor drill-through, exercise wiki/hotlinks/classification badges, citations, and superset/circuit/set-rep-load UI |
| **P3.4** | Tester | All P2 tasks | End-to-end integration test on `Pixel_8_API_34` in airplane mode, including an action-linked insight, a muscle/exercise wiki citation and hotlink journey, a color+label check, a straight/superset/circuit planning journey, and local UI-event opt-in/disable/purge |
| **P3.5** | Tester | P2.5, P2.6, P2.8, P2.10, P2.11, P2.12, P2.13 | Boundary suite: empty data, streak breaks, negative balance, date boundaries, migrations, insufficient coverage, baseline windows, imported-history separation, citation/evidence completeness, wiki missing-translation/alias fallback, hotlink false positives, invalid block/exercise combinations, local UI-event retention/disable |
| **P3.6** | Tester | P3.1–P3.5 | Test report, coverage report, analytics reconciliation evidence, citation/veracity and wiki/hotlink evidence, accessibility/color checks, defect status, and pass/fail recommendation |

**Coverage definition:** "core logic" means pure domain/use-case code for economy, recovery,
diversity, avatar state, milestone triggering, streak/date-boundary rules, goal evaluation,
analytics aggregation/window/coverage/insight selection, and workout block/set/load validation. UI
widgets, generated Drift code, and platform glue are excluded from the 70% line target but must
still have widget/integration coverage where behavior matters. Analytics totals must be reconciled
independently against source rows; exercise evidence/wiki coverage is a content-completeness check,
not line coverage.

**Formal Approver checkpoint:** test report, analytics reconciliation evidence, exercise wiki/
citation/veracity coverage, color+label accessibility, hotlink/block evidence, and defect status
before any Phase 2 PR merges to `develop`. No open blocking bugs.

**Approver acceptance (2026-12-30):** the Approver reviewed the Phase 3 package and signed review
build and accepted P3.6 with “looks good proceed.” Post-sign-off regression B-008 was fixed in
`c532f5a` and verified (analyzer clean, 622 tests, device scroll check) before the Phase 4 release
tag. The Approver then authorized the stable tag and chose to keep the private journal local
(D-51).

### Phase 4 — Integration and Release

| ID | Owner | Depends on | Deliverable |
|---|---|---|---|
| **P4.1** | Approver | P3.6 sign-off | Merge Phase 2 feature branches into `develop`; rerun full CI on `develop` — **done** (`92c1693`, CI green; B-008 fix `c532f5a` subsequent) |
| **P4.2** | Coder | P4.1; D-04 | `fvm flutter build apk --release`; APK artifact and build log — **done** (local 75.5 MB signed build; production workflow build succeeded) |
| **P4.3** | Tester | P4.2 | Inspect merged **release** manifest/APK and static imports; confirm zero `android.permission.INTERNET`, zero runtime network dependency; verify D-34 release-only audit — **done** (local and published APK audited, zero INTERNET, data-free, production certificate) |
| **P4.4** | Approver | P4.2, P4.3 | Merge `develop` to `main`; tag `v1.0.0` — **done** (`adef190`, tag `v1.0.0`, workflow `52903572499`) |

Release is from `main`, after P4.3. A tagged artifact without P4.3 evidence is not accepted.
**Release:** <https://github.com/lyndon-bot/chakra/releases/tag/v1.0.0> (stable, production-signed,
data-free; evidence in [PHASE4_RELEASE_EVIDENCE.md](PHASE4_RELEASE_EVIDENCE.md)).

---

## 6. Open decisions

Defaults marked "applied" are already used by ENV/PLAN; the Approver may override them before the
relevant task. "Confirmed" entries were selected by the Approver on 2026-12-29. Decisions needed
before Phase 2 are explicitly gated.

| ID | Decision | Status / resolution | Needed by | Owner |
|---|---|---|---|---|
| **D-01** | `.wslconfig` resource policy | Applied: `nestedVirtualization=true` only, preserving 31 GiB / 16 CPU; optional minimum 8 GiB / 4 CPU if a cap is required | P0.1 | Approver |
| **D-02** | Android compile/target SDK | Applied: platform 36, build-tools 35.0.0, compileSdk/targetSdk 36 (Flutter defaults), API 34 AVD. Override to targetSdk 34 only after compatibility validation | P0.3, P1.0 | Approver + Infra |
| **D-03** | App identity | Applied: applicationId `com.lyndonbot.zen_monkey`, label "Zen Monkey", Dart package `zen_monkey` | P1.0 | Approver |
| **D-04** | Release signing | Local debug-signed release APK for this personal build, or a keystore outside the repo. Never commit keys | P4.2 | Approver |
| **D-05** | Feature proposals PF-001..PF-009 | **Approved 2026-12-29; numbered F-011–F-019:** F-011 hydration, F-012 profile/onboarding/settings, F-013 goals/progress, F-014 initial history bootstrap (inactive per D-09), F-015 analytics/trend engine, F-016 insight cards, F-017 exercise wiki/taxonomy/veracity, F-018 exercise wiki/hotlink/classification UI, F-019 workout blocks/load. PF labels remain proposal aliases; production code uses F IDs | Phase 2 | Approver |
| **D-06** | Avatar, Zen Stability, Zen Aura formulas and 5-stage thresholds; handling of unlogged dimensions | **Confirmed 2026-12-30; P1.9 accepted and merged as `cc4f519`:** 0–100 dimensions from rolling-7 manual-origin P1.10 values; Aura = GM of four visual dimensions; Stability = GM(Exercise=GM(Muscle, Posture), Coat, Mental, Hydration); stage bands 20/40/60/80 with ±2 hysteresis and one step per local day; unknown is null, never zero; weight is excluded from every avatar input; stage retained on ordinary gaps and cleared when supporting evidence is deleted. Recorded in [SCORING.md](SCORING.md). | P1.9; P2.4 | Design + Approver |
| **D-07** | Economy, scoreboard, and milestone details | **Confirmed 2026-12-29 (Approver):** final rules are in [ECONOMY.md](ECONOMY.md). Workout/exercise completion earns **Light 10 / Steady 20 / Hard 30**; meal with 3+ colors +5, sleep target +10, hydration target +5, weekly full attendance +50 (3+ distinct local workout days in a Mon–Sun week), blind-spot-free week +30 (all 24 groups covered in the week); one reward per source event; append-only local ledger with no negative balance; local-day/week boundaries; no retroactive coins/streaks/milestones from imported or starter history; retroactive logs cost 10, max 2 per week; streak is consecutive local days with a completed workout. Exercise/workout completion is live in the review build; meal/sleep/hydration/weekly/blind-spot triggers and spending controls are recorded for later features. | P1.9/P2.5; review economy prototype | Design + Infra + Approver |
| **D-08** | Recovery/score normalization, goal periods and rollover, weight display bands/trend-arrow rules | **Confirmed 2026-12-30; P1.9 accepted and merged as `cc4f519`:** recovery `D = 100 × min(1, duration/target_min, target_max/duration)`, quality/feeling ×20, weighted 0.4/0.35/0.25, all three inputs required, 1-decimal half-up; goals support natural day/week/month periods, one active goal overall, periodic auto-advance without replay, once goals complete/archive; weight trend arrow uses 28-day medians with ±1% guard, range band uses personal 90-day Q1–Q3, no weight goal/rate/avatar/coin reward. The accepted follow-up migrations for `sleep_logs.recovery_feeling` and goal metric/lifecycle fields are accepted and applied as schema v2 (merged as `3f3fce4`, with a v1 -> v2 migration test); schema v2 is current. Recorded in [SCORING.md](SCORING.md). | P1.9; P2.3/P2.8 | Design + Approver |
| **D-09** | Workout-history import policy | **Resolved 2026-12-29:** keep runtime import/F-014 inactive; raw PDF stays local; P1.7 may use aggregate-only findings, no runtime history import and no retroactive coins/milestones until the PDF year/date range is confirmed | P1.7 | Approver |
| **D-10** | Health Connect / optional device health import | Defer from v1.0; if added later, separate scope/permission review | P1.9 | Approver |
| **D-11** | UI language/localization | **Confirmed 2026-12-29 via D-28:** English + Spanish for app UI, wiki, labels, aliases, and hotlinks now; localization-ready for more; citations remain in source language | P1.0/P1.9 | Approver |
| **D-12** | Local data backup/export | Out of scope for v1.0; document that local-only data is lost on uninstall unless a later backup feature is approved | Before release | Approver |
| **D-13** | Analysis target | **Confirmed 2026-12-29:** in-app user analytics first; project-development metrics are optional and separate | P1.10 | Approver |
| **D-14** | Data Analyst authority | **Confirmed 2026-12-29:** Data Analyst owns metric definitions, analytics engine, and analytics tests; Coder owns insight/screen UI | P1.10, P2.10 | Approver |
| **D-15** | Insight method and action claims | **Confirmed 2026-12-29:** deterministic local rules with action provenance and explicit comparisons; no causal claims, labeled associations, or AI narratives in v1.0 | P1.10, P2.11 | Approver |
| **D-16** | Improvement baseline and coverage | **Confirmed 2026-12-29:** previous equal-length window + user's personal target by default; below minimum coverage = `insufficient_data` | P1.10 | Approver + Data Analyst |
| **D-17** | First-release analytics metrics | **Confirmed 2026-12-29:** include workout, sleep/recovery, nutrition color/processing, hydration, Zen Coin/streaks/goals, avatar/Zen Stability, strength volume, and nutrition quality dimensions | P1.10 | Approver |
| **D-18** | Insight surfaces | **Confirmed 2026-12-29:** inline cards on existing charts/scoreboard/home plus a weekly recap card; no dedicated Insights tab in v1.0 | P1.10, P2.11 | Approver + Design |
| **D-19** | Action-data boundary | **Confirmed 2026-12-29:** explicit health logs, goals, economy actions, plus local navigation/screen events; no network or external telemetry. UI-event fields/consent/retention are D-24 | P1.10 | Approver |
| **D-20** | Profile normalization owner (P1.7) | **Confirmed 2026-12-29:** Data Analyst with Design review instead of Infra; Infra keeps schema ownership | P1.7 | Approver |
| **D-21** | Analytics schema support | **Confirmed 2026-12-29:** add fields for actual sets/reps/load and nutrition quality (fiber richness, protein-source quality, water content); P1.10 specifies, P1.4 implements. Tracks B-003 | P1.4 | Approver + Infra + Data Analyst |
| **D-22** | Exercise/muscle wiki coverage and surfaces | **Confirmed 2026-12-29:** all **897 reference exercises** plus the 24 groups and 63 canonical muscle/region entries; wiki entries/hotlinks across the exercise library, workout builder, and inline app terms; use the 897 catalog as the full reference set | P1.11, P1.12, P2.12 | Approver + Exercise Scientist + Design |
| **D-23** | Evidence standard and citation-link behavior | **Confirmed 2026-12-29:** per evidence claim, 1+ peer-reviewed journal article/review **and** 1+ `.edu`/institutional educational source, with readable per-citation takeaway; explicit system-browser hand-off allowed for links; app remains without `INTERNET` | P1.11, P1.12, P2.12 | Approver + Exercise Scientist |
| **D-24** | Local UI-event policy | **Confirmed 2026-12-29:** off by default; opt-in; screen ID/time only; no notes/inputs/content; purge on disable; local-only, no network/third-party | P1.10 | Approver + Data Analyst |
| **D-25** | Exercise veracity definition/display | **Confirmed 2026-12-29:** claim-level E1–E4 evidence grades with citations, caveats, and review dates; no numeric “truth” score and no single exercise-wide grade | P1.11, P1.12 | Approver + Exercise Scientist |
| **D-26** | Equipment taxonomy and color semantics | **Confirmed 2026-12-29:** primary color by equipment family; broad equipment family/subtype catalog (not every vendor model); labels/icons/shapes for class, body areas, block format, and evidence grade; accessibility/contrast checks | P1.11, P1.13 | Approver + Exercise Scientist + Design |
| **D-27** | Workout structures and load semantics | **Confirmed 2026-12-29:** straight sets, supersets, circuits; target/actual sets, reps, load units (kg/lb), rest, RPE; training load may be displayed exactly; body weight remains trend arrows/range bands only | P1.11, P2.13 | Approver + Exercise Scientist + Coder |
| **D-28** | Wiki localization languages | **Confirmed 2026-12-29:** English + Spanish now for wiki, UI labels, aliases, and hotlinks; localization-ready for more; citations remain in source language | P1.11, P1.12, P2.12 | Approver + Design |
| **D-29** | Hotlink and search behavior | **Confirmed 2026-12-29:** curated term IDs + aliases; explicit/local hotlinks; tap opens local sheet with back path; search/filter by equipment, body area, and class; evidence-grade browsing is claim-level, not an exercise-wide filter; no broad auto-link of common words | P1.11, P1.13, P2.12 | Approver + Exercise Scientist + Coder |
| **D-30** | Exercise Scientist authority | **Confirmed 2026-12-29:** content/rubric/contracts ownership; Coder implements UI/data layer; Design owns visual tokens; Infra owns schema | P1.11, P1.12 | Approver |
| **D-31** | Source/license for the 897-exercise reference catalog | **Confirmed 2026-12-29:** pin [`founden-bot/muscle-map`](https://github.com/founden-bot/muscle-map) exercise data at **tag 1.2.2** (commit `e88b959104a10209901834404c7e6160af413a3b`); IDs/names base from [`free-exercise-db`](https://github.com/yuhonas/free-exercise-db), Unlicense. **Do not use muscle-map artwork**; use our approved body SVG. Attribute both projects ([ATTRIBUTIONS.md](ATTRIBUTIONS.md)); counts verified 897 exercises/63 regions/24 groups; no runtime network dependency | P1.12 | Approver + Exercise Scientist |
| **D-32** | Evidence exception for insufficient claims | **Confirmed 2026-12-29:** claims with no adequate direct evidence are shown as E4 without the 2-source requirement; E1–E3 claims still require 1 journal + 1 institutional source. Omission is allowed when safer | P1.11, P1.12 | Approver + Exercise Scientist |
| **D-33** | Canonical 63-entry scope vs source grouped regions | **Confirmed 2026-12-29:** use **all 63 group-bearing source regions** (61 muscle regions + 2 tendon regions) as the canonical muscle/region set; the source README's 50 count is superseded. Must map 63→24 groups and publish canonical names/aliases in P1.11; no further merging | P1.2, P1.11, P1.12 | Approver + Exercise Scientist + Design |
| **D-34** | Development-only INTERNET permission | **Confirmed 2026-12-29:** keep Flutter's standard INTERNET permission in debug/profile tooling manifests for hot reload/VM service; release APK/manifest must have zero `android.permission.INTERNET`. CI/P4.3 audit the release artifact/code | P1.0, P1.6, P4.3 | Approver + Infra + Planner |
| **D-35** | Review-only local account and mapped-history preview | **Confirmed 2026-12-29 (Approver):** for the review gate only, add a local on-device passcode account (no server/sync), build the review artifact in debug/profile with INTERNET, and show session-level mapping of the supplied journal with raw data kept on-device/gitignored and out of Git/CI/docs/screenshots. Production F-014 remains inactive; P1.7 remains aggregate-only and the release stays offline/zero-INTERNET. | Review build only; no production scope change | Approver + Planner |
| **D-36** | Per-revision GitHub review releases | **Confirmed 2026-12-29 (Approver):** each revision pushed to a `review/**` branch is published as a downloadable GitHub Release from that commit, built by GitHub Actions, with the profile-mode review APK, the release-mode production APK for offline audit, and SHA-256 checksums. Releases never include raw journal/profile data, a seed, or screenshots, except the D-39 approved public starter JSON; the production APK remains zero-`INTERNET`. **See D-37/D-39:** the review pre-release asset set is now the review APK only; the production APK is published in stable production releases; D-39 approves the bundled starter JSON. | Review release pipeline; all review handoffs | Approver + Planner/Infra |
| **D-37** | Release channels, stable signing, and first production profile | **Confirmed 2026-12-29 (Approver):** review releases are unstable GitHub pre-releases (review APK + SHA-256 checks) signed with a stable review key; stable production releases are semver tags `vMAJOR.MINOR.PATCH` on `main` signed with a separate production key and carry the production APK. Keys live only in GitHub Actions secrets; no keystores in Git. The supplied journal is the intended data source for the first production profile. D-39 (below) later approved the mapped starter JSON for public bundling; the raw PDF and imported profiles remain local-only and production history import remains a separate task. | Release channels; future F-014 activation | Approver + Planner/Infra |
| **D-38** | Review-gate local profile import | **Confirmed 2026-12-29 (Approver):** the review Account area may import a local profile-mapping JSON through the system file picker, validate it, and copy it into on-device app-support storage. Import is local-only, makes no network call, accepts only profile JSON, and does not include any data in release assets. It remains review-only; production F-014 import and first-production-profile activation remain separate tasks. | Review import / future F-014 | Approver + Planner/Coder |
| **D-39** | Public starter profile mapping | **Confirmed 2026-12-29 (Approver):** the mapped journal JSON (`assets/data/starter_profile.json`) is approved as public bundled starter data in the repository and release APKs. The review app falls back to it only when no local profile/import exists. The raw PDF, imported profile files, and private account/device data remain local-only and gitignored. This is the sole exception to the otherwise data-free public release rule. | Starter profile; first production profile | Approver + Planner |
| **D-40** | Exercise-detail extension (accepted) | **Confirmed 2026-12-29 (Approver); review prototype accepted and merged 2026-12-29 (`725938e`):** add per-exercise affected-area body maps for all 897 reference exercises with relative contribution levels (100/60/30), target vs supporting muscle groups and mapped sub-regions, training-progress growth, saved effort tiers, and same-target hot swap; use the accepted Zen Monkey visual system. Review-only until production F-IDs are approved. | Exercise-detail prototype; future production exercise-detail scope | Approver + Planner/Coder |
| **D-41** | Growth means training-load progress | **Confirmed 2026-12-29 (Approver selection):** compare the latest and previous comparable group exposures using parsed `sets × reps × load` from the journal. It is not muscle size, recovery, or medical status; missing comparable load is shown as unspecified. | Exercise-detail prototype; P1.10/P2.10 analytics alignment | Approver + Data Analyst |
| **D-42** | Early mapping-date inference | **Confirmed 2026-12-29 (Approver direction):** infer year 2026 from weekday alignment (78 of 80 labelled headings; two inconsistent labels) and group the 239 undated early lines into 18 inferred sessions dated May 12–Jun 20, 2026 on a 3-session/week cadence. Mark every guessed date as low-confidence, retain the original undated lines, and do not present the dates as recorded. | Starter mapping; P1.7 reconciliation | Approver + Data Analyst |
| **D-43** | Saved effort tiers and hot swap | **Confirmed 2026-12-29 (Approver selection):** saved-exercise tiers Light/Steady/Hard are user effort preferences, not automatic exercise difficulty. Hot swap prefers exercises that keep all current target groups (exact target sets first); if none exist, the closest overlap is labelled; a saved exercise keeps its tier when swapped. Saves are device-local. | Exercise-detail prototype; future F-018/F-019 extension | Approver + Planner/Coder |
| **D-44** | Exercise how-to diagrams and step flow | **Confirmed 2026-12-29 (Approver selection); review accepted and merged 2026-12-30 (`cc1ae30`):** use licensed **RepDB free-tier** flat illustrations where exact or base-safe matches exist, label base-movement illustrations, and add a written step-flow guide for every exercise from the public-domain **free-exercise-db** JSON. Never ship the free-exercise-db image files (copyright unresolved). 304/897 exercises have a licensed RepDB illustration; 897/897 have written steps (2 source gaps filled by labelled review-authored paraphrase). The review how-to guide is English-only; P1.12 is accepted separately (2026-12-30), and production how-to localization/F-ID scope remains pending. | Review how-to guide; F-017/F-018 extension | Approver + Planner/Coder |
| **D-45** | Fivefold Garden monkey preview | **Confirmed 2026-12-29 (Approver selection); review accepted and merged 2026-12-30 (`cc1ae30`):** restore the monkey in the exercise library/detail and let the reviewer preview **all five** stages. The selected stage is a preview, not a history-derived avatar state; D-06 is confirmed (see SCORING.md). | Review monkey HUD; future F-001/F-010 | Approver + Design |
| **D-46** | Review exercise completion as a workout event | **Confirmed 2026-12-29 (Approver selection); review accepted and merged 2026-12-30 (`cc1ae30`):** "Complete practice" on an exercise records a new local workout event and awards Zen Coins under D-07; imported/starter history starts with zero coins and never earns retroactive rewards. Only this exercise/workout trigger is live in the review; other D-07 triggers and spending are recorded but not wired. | Review economy; F-005/F-019 extension | Approver + Planner/Coder |
| **D-47** | P1.10 analytics contract details | **Confirmed 2026-12-30; P1.10 review accepted and merged as `ed980e7`:** 18 metric IDs across 15 confirmed families; local-day/rolling-7/Monday–Sunday-week/calendar-month windows with partial-prefix baselines; coverage modes and gates (calendar 0.5, records 0.8 plus minimum evidence, authoritative, meta); final insight object v1; local usage events off by default, opt-in, screen ID/time only, 30-day retention, purge on disable; P1.4 schema delta for workout sessions/sets, nutrition-quality enums, captured local dates/origin, usage_events, indexes, and invalidation. D-06/D-08 outputs are consumed, not recomputed. Recorded in [ANALYTICS.md](ANALYTICS.md). | P1.10; P1.4/P1.5 | Data Analyst + Infra + Approver |
| **D-48** | P1.4 schema/migration details | **Confirmed 2026-12-30; P1.4 review accepted and merged as `cd47a5d` (release `review-5a69780`):** initial Drift schema v1 with 34 tables covering profile/daily logs, workout plans/blocks/items/logs/set logs, the append-only Zen ledger, milestones/quotes/monkey state, canonical muscle/body/equipment taxonomy, exercise reference/wiki/claims/citations/terms/localized text, and usage events. Analytics fields (captured local date/origin, workout sessions/sets/load, nutrition quality enums, usage events) and P1.11 wiki/equipment/evidence tables are present; `user_profiles.time_zone` and set-log local date/origin/timestamps support analytics; `workout_set_logs.exercise_id` is required for ad-hoc and planned sets; `weight_logs` is local trend-only; ledger UPDATE/DELETE and INSERT OR REPLACE are rejected by declared triggers plus `recursive_triggers`. Snapshot `test/drift_schemas/zen_monkey_v1.json` (34 tables/27 indexes/2 triggers) and 4 schema tests pass. Detailed mapping in [SCHEMA.md](SCHEMA.md). | P1.4; P1.5 | Infra + Data Analyst + Approver |
| **D-49** | P1.8 quote library review | **Confirmed 2026-12-30; P1.8 review accepted and merged as `70959af` (release `review-c8a1305`):** 62 quotes across Zen/Buddhism 16, Greek philosophy 16, Stoicism 15, and pre-Qin Daoism 15; original-language excerpts with fresh EN/ES renderings and EN/ES commentary; source edition, license, and provenance per entry; themes/tone notes; apocryphal/misattributed quotes omitted (including "let food be thy medicine" and Will Durant's Aristotle paraphrase). Source families: SuttaCentral (8), Chinese Wikisource (23), Perseus (26), The Latin Library (5). Accepted for v1.0; Perseus CC BY-SA/legal authorization review, Wikisource/Latin Library attribution, Spanish localization review, and release credits remain gates before commercial/F-006 use. The SPEC §9 Hippocrates/milestone copy recommendation was adopted. F-006/P2.6 wiring and quote-table seeding/mapping remain separate work. Recorded in [QUOTES.md](QUOTES.md). | P1.8; P2.6; release credits | Design + Approver |
| **D-50** | Owner journal import and rewards exception | **Confirmed 2026-12-30 (owner direction):** the owner chose `private/profile/review_profile.json` (kept outside Git/APKs) as the local import file and approved F-014 reactivation only through the production local file-picker import (P2.14). Owner-authorized imported dated sessions are stored with `origin=imported`; each confirmed dated session earns the D-07 workout reward (Light 10 / Steady 20 / Hard 30; effort chosen in the import UI, default Steady because the source has no effort tags) via `ZenEconomyService.recordWorkoutCompletion` with stable `owner_import:` source keys, and the existing ledger/scoreboard streak includes those workout entries. Inferred early sessions carrying `date_iso` are included and flagged; undated entries and entries without valid dates are skipped. Re-import is idempotent. **Scope is strictly this explicit owner import path:** ordinary imported/starter history, weekly attendance and blind-spot bonuses, milestones, avatar, and all other D-07/D-09 exclusions remain unchanged. No schema/migration, asset, permission, network, or private-file commit at the original P2.14 scope; the later owner-approved mapping schema v3 is recorded separately in D-52. See [P2.14_OWNER_IMPORT.md](P2.14_OWNER_IMPORT.md). | P2.14; F-014 reactivation | Approver + Coder |
| **D-51** | Future-version owner data continuity | **Owner request 2026-12-30, implementation clarified by the owner's local-first constraints:** future versions must make the owner's journal data usable without re-entry. D-50 and the production audit keep the private journal and raw PDF out of public Git and public release APKs. The continuity implementation is local: retain `private/profile/review_profile.json`, preserve the emulator app database across same-signing-key updates (`adb install -r`, as verified for the B-008 build), and push/re-import the private file whenever the signing key or device changes. A non-public owner build that embeds/auto-imports the data is **not implemented** and would require an explicit separate owner decision; no private data was added to a public artifact. | Phase 4; future versions | Approver + Coder |
| **D-52** | Owner-import exercise mapping, muscle groups, and remap | **Owner-directed 2026-12-31:** after confirming v1.0.1 import worked, the owner directed "show their muscle groups and match everything allow me to remap in app as well". The import therefore captures the journal's own muscle-group tags, maps every dated exercise to an approved exercise using canonical ID / normalized alias / curated alias / deterministic name+muscle-group similarity fallback, labels automatic similarity matches for review, and exposes in-app Remap per session and from Training -> Log -> Exercise mappings. Schema v3 adds local `owner_import_entries` (source labels/groups, current map, method); remapping a source label updates all occurrences and rebuilds imported sets while preserving manual sets and the append-only reward ledger. Similarity matches are approximate and remain owner-correctable; no exact canonical ID is fabricated. All source data stays local under D-51; public artifacts remain data-free. Evidence: [PHASE5_EVIDENCE.md](PHASE5_EVIDENCE.md). | P5.5; owner import; v1.0.2 | Approver + Coder |
| **D-53** | Imported sessions count toward analytics | **Owner-directed 2026-12-31:** "let the imported sessions count, towards analytics." `M-WRK-01`–`M-WRK-04` now include owner-imported workout sessions and sets in primary values and coverage. General imported history, and imported meals/sleep/water, remain excluded unless separately approved. The D-50 owner-import reward/streak path is unchanged. Avatar exercise/posture inputs now see owner-imported workout data, but a stage still requires all D-06 dimensions. Evidence/tests updated; see [ANALYTICS.md](ANALYTICS.md). | Phase 6; v1.1 candidate | Approver + Coder |
| **D-54** | Body composition tracking | **Owner-directed 2026-12-31:** "add weight as a trackable metric, with body fat percentage and muscle density." Schema v4 extends `weight_logs` with optional `body_fat_pct` (0–80) and self-rated `muscle_density_rating` (1–5), both nullable and local-only; derived lean mass is computed from weight × (1 − body-fat %) and never stored. The Progress > Body tab logs, edits/deletes, charts weight, body fat, and density; self-ratings are explicitly subjective and not medical measurements. This owner-directed self-tracking view intentionally displays local weight and derived lean mass to one decimal (D-54 exception); all other weight surfaces, analytics, goals, avatar, and economy remain trend/no-decimal and weight never influences rewards, avatar, or goals. | Phase 6; v1.1 candidate | Approver + Coder |
| **D-55** | Cardio points and visual improvement | **Owner-directed 2026-12-31:** "add cardio as an aspect with point visualizations and improvements." Local deterministic cardio points use minutes × effort factor (Light 1.0 / Steady 1.5 / Hard 2.0; missing effort 1.0). They are a private movement-reflection score, not Zen Coins, calories, or medical advice. Progress > Cardio shows daily/weekly points, 7-day improvement, recent cardio, and logs cardio sessions; existing owner-imported cardio sessions with duration count under D-53. No schema change or economy ledger change. | Phase 6; v1.1 candidate | Approver + Coder |
| **D-56** | Exercise video links | **Owner-directed 2026-12-31**, selection "vetted direct videos + search fallback": 14 curated direct YouTube tutorial links were verified via YouTube oEmbed on 2026-12-31; every other approved exercise gets a YouTube search link. Links open the user's external browser/YouTube app; videos are not bundled and the production app keeps zero `INTERNET`. The dataset is convenience metadata, not a new wiki claim, and links should be re-verified periodically. | Phase 6; v1.1 candidate | Approver + Coder |
| **D-57** | Positional emphasis guidance | **Owner-directed 2026-12-31:** "include positional aspects to the exercises and how that effects muscle growth." A curated guide groups 12 exercise families by angle, grip, stance, or body position and compares each variant's approved catalog target regions at runtime. The UI labels this general setup information, not a promise of muscle growth or medical advice; no new anatomical claims or wiki review states were created. | Phase 6; v1.1 candidate | Approver + Coder |
| **D-58** | Two-phone Bluetooth shared workout | **Owner-directed 2026-12-31**, selection "full two-phone synchronized workout": paired phones connect over authenticated Bluetooth Classic RFCOMM with a custom Zen Monkey service UUID. The room shares only monkey stage, workout kind, completed/total set counts, duration, and short cheers; each phone retains its own local workout log, and notes/profile details/raw logs are never sent. Runtime uses Bluetooth connect for hosting and the paired list, and connect + scan for the guest RFCOMM connect because the plugin cancels discovery first; the scan grant is never-for-location on Android 12+, while Android 30 and below maps it to the plugin's capped legacy location declarations. Advertising remains removed and Bluetooth hardware optional. App use works without Bluetooth. Both phones must be paired in Android settings first. Verified end-to-end on a paired API 34 + API 36 emulator pair (presence, cheers, live session summary); physical two-phone confirmation is still recommended. | Phase 6; v1.1 candidate | Approver + Coder |
| **D-59** | Encouragement, motion, and app icon | **Owner-directed 2026-12-31:** "build an encouragement system" and "improve the UI ... animated and interactive", plus "make icon for the application." Home adds a local data-aware encouragement card (existing analytics only, no network, no rewards) with user-cyclable messages. Shared page transitions, interactive chart tooltips, animated metric switches, and launcher/adaptive/splash icon artwork use the existing local SVG avatar. No schema or permission changes; no private data added. | Phase 6; v1.1 candidate | Approver + Coder |
| **D-60** | Phase 7 offline sharing, interactive coverage, broader motion, and seeded monkey appearance | **Owner-directed 2026-12-31:** "add an ability to share workouts with fun images over whatsapp embedings", "muslce group coverage should be an interactive image", "animate all images and numbers and charts", "give me a new release to use", and "make the zen monkey data driven, aspects of its color, shape, height, clothing items ... based on the times, activites, streaks ... randomly started from a seed ... as the monkey moves along its progression tree." **Implementation:** (1) locally rendered workout PNG + caption handed to Android's share chooser, where WhatsApp appears when installed; no upload, no link-preview web host, zero `INTERNET`; (2) Avatar coverage becomes a front/back coverage image plus tappable group illustrations and animated percentages; (3) shared finite reveal/count-up/chart animations cover production images, headline numbers, and all fl_chart charts; (4) `MonkeyAppearance` derives a stable per-profile seeded colour/form/height/outfit identity and evolves it from completed practice count, recent strength/cardio/mobility counts, workout streak, visual levels, and Fivefold Garden stage, rendered from approved scene/figure/front split art plus original clothing overlays. **Release:** the owner explicitly selected **Production v1.1.0 on GitHub** and image+caption sharing via the Android share sheet; no link-preview embeds were added. Evidence: [PHASE7_EVIDENCE.md](PHASE7_EVIDENCE.md). | Phase 7; v1.1.0 release | Approver + Coder |
| **D-61** | Phase 8A modern facelift | **Owner-directed 2026-12-31** after reviewing v1.1.0: "I want to do a facelift and make this application look and perform modernly" plus visible quotes, workout statistics/progress over time, a dedicated Start Workout mode with timers/durations, and a modern navigation/motion system. Implemented locally in the working tree: remove the duplicate shell AppBar and add a state-preserving animated tab stack; modernize the theme/cards/buttons/inputs/tabs; Home Today hero + quick actions + daily reflection + workout momentum; new quote library; Progress Workouts tab with weekly aggregates/charts (4/12/26 weeks); immersive Gym Mode with elapsed timer, pause/resume, plan/default rest timer, ±15 s/skip, finish saving timer-derived duration; durations flow into the existing local share card/caption. Planner/Design subagents supplied specs for the follow-on wave. No new release/tag is authorized. Evidence: [PHASE8_PLAN.md](PHASE8_PLAN.md). | Phase 8A; local candidate | Approver + Coder |
| **D-62** | Phase 8B owner feature wave (F-020–F-035) | **Owner-requested 2026-12-31** (haptics/audio feedback, logged animation + points reveal, daily-wisdom notifications, muscle-group progress drill-down, immersive gym refinement, autofill/suggestions, quick planner, set/rep timing, form/injury-risk warnings, local meal-photo recognition, per-exercise pause/stop, shared exercise/machine dual mode, quote loading screen, first-use tutorial, preferences-only developer/explain mode, cross-module consistency). The Planner produced a dependency-aware proposal and the Design role produced interaction/motion specs. High-risk scope is gated on explicit owner/legal/Exercise Scientist decisions: no medical advice/risk scores or invented injury data; no unlicensed ML model; no server push; no merged shared logs/coins; no new INTERNET. The owner approved the safe-first sequence on 2026-12-31 (F-020/F-021/F-023/F-025/F-026/F-030/F-033 first, then scoped F-022 local notifications, F-029 local plate-color scan, and F-028 neutral training-load caution; F-027/F-032/F-034/F-031 remain gated as documented in [PHASE8_PLAN.md](PHASE8_PLAN.md)). | Phase 8B; batches 1–2 Tester-signed-off, F-022/F-034/F-035 + deferred gates pending | Approver + Planner + Coder/Tester |
| **D-63** | v1.2.0 production release approval | **Owner-approved 2027-01-01** after reviewing local candidate 1.2.0+15 (898 tests, Tester-signed batches, API 34 verification): proceed to merge develop → main and publish the v1.2.0 production release through the existing GitHub Actions tag workflow. Owner accepted the current F-022 quote notification content with P1.8 gate/attribution/license and the current scoped F-028 neutral 25% week-prefix caution with its copy/surface/transient-dismiss behavior; P1.8 legal/credits/ES review and final legal/Exercise Scientist review remain documented gates. | v1.2.0; release approved | Approver + Router |
| **D-64** | Remaining wave decisions (2027-01-01) | **Owner-approved 2027-01-01:** F-034 read-only Preferences-only formula reference (Zen Coin rewards/caps, cardio points, strength volume, muscle attribution, load check, weekly/streak bonuses, daily quote index; no editing/raw dumps/cheats); F-027 automatic set/rep timing authorized for schema v5 design and implementation; F-032 real-boot quote loading view approved (no artificial delay); F-031 shared exercise/machine dual mode approved to proceed after owner reported B-011 physical two-phone check passed. These are post-1.2.0 work; each remains subject to its safety/privacy/timing and role gates. | Post-1.2.0; approved | Approver + Planner |
| **D-65** | 3D visual-pass integration (F-036) and duplicate exercise detail (B-017) | **Owner direction 2027-01-01:** integrate the 3D render proposal from `feature/3d-visual-passes` (`bbb8e90`) on a review branch behind a staged toggle, preserving accepted SVG/photo assets; Approver must allocate/sign off before replacement. Also fix the owner-reported duplicate exercise-detail UI. Owner is the source for both; F-036 allocated as proposal, sign-off pending review build. | Review branch; B-017 fix; post-1.2.0 | Router + Coder + Tester |
| **D-66** | v1.2.1 bugfix production release | **Owner-approved 2027-01-01:** publish a v1.2.1 bugfix release now for the duplicate exercise-detail fix (B-017), before the F-036 3D integration. Explicit production release approval; F-036 is not part of v1.2.1. | v1.2.1 release | Approver + Router |
| **D-67** | F-036 asset sign-off and follow-up scope | **Owner-approved 2027-01-01:** accept the staged 3D visual passes and merge `review/3d-visual-passes` into `develop`; add the 3D technique illustrations to the production ExerciseDetailPage; optimize the idle-frame packaging before any production release of F-036. No production release of F-036 is authorized by this approval. | Post-v1.2.1 work | Approver + Router + Coder + Tester |
| **D-68** | F-036 production release timing | **Owner decision 2027-01-01:** bundle F-036 with the remaining approved features F-034/F-027/F-032/F-031 before the next production release. F-036 stays merged in `develop`; latest review candidate `review-9d4bb2a`; do not publish an F-036-only production release. | Next bundled release | Approver + Router |
| **D-69** | F-027 timing capture contract | **Owner-approved 2027-01-01:** explicit **Start set** tap then foreground-active automatic timing, with optional **Mark rep** taps recording between-mark intervals; no manual pause; auto-pause/resume with app lifecycle; no app-kill resume; completed new sets persist timing; editing existing sets never creates timing; rep rows only when mark count matches saved reps; schema v5 uses `workout_set_logs.timing_active_ms` and `workout_rep_timings` (unique per set/rep index); no per-rep sensor inference; storage only, no new analytics metric/aggregate until a Data Analyst/owner contract. | Bundled next release | Approver + Planner + Coder |
| **D-70** | F-031 shared dual-mode protocol v2 | **Owner-approved 2027-01-01:** protocol v2-only host-owned shared queue of canonical exercise IDs with optional equipment subtype (safety cap 20), per-person active-item completed-set count, latest set reps/load/RPE, existing monkey stage/session summary/cheers; explicit affirmative consent on both phones before any workout field is sent; hello/version negotiation; host queue control, guest read-only; leave/Stop sharing revokes/closes immediately, clears in-memory partner state, no auto-reconnect; no persistence of partner data, accounts, cloud, merged logs, combined rewards, or ranking. | Bundled next release | Approver + Planner + Coder |
| **D-71** | v1.3.0 production release and T5 feature-ID resolution | **Owner-approved 2027-01-01:** after T5 Tester PASS, the owner directed "merge and give me a deploy" and selected Production v1.3.0 release in the deploy-channel confirmation. T5 is recorded as the owner-approved F-036 interactive-motion extension (no new F-ID created), merged to develop at 56d6978. Authorized: merge develop→main, update v1.3.0 production release notes for F-027/F-031/F-032/F-034/F-036 + T5, tag v1.3.0, and publish through the production workflow. Existing legal/device follow-ups remain documented and are not waived. | v1.3.0 production release | Approver + Router |
| **D-72** | Post-v1.3.0 shared body-map 2D revert | **Owner-directed 2027-01-01:** "revert the 3d body to a 2d image across the application." Shared muscle body maps use the accepted 2D SVG body and layer diagrams everywhere; the 3D body-atlas app assets are removed from packaging while render masters remain archived. 3D avatar and exercise-technique passes remain unchanged. No production/patch release approval is implied. | Post-v1.3.0 patch candidate | Approver + Router + Coder |
| **D-73** | T6 launch, ambient, shimmer, wipe, and offline sound implementation | **Owner-directed 2027-01-01:** implement the companion T6 motion set in Zen Monkey: app-open garden reveal, three ambient scroll layers with manifest parallax/opacity and reduced-motion hide, loading-card shimmer, tab mist wipe over the 300 ms crossfade, and the 9-file offline sound library with event map/gains/rate limits/silent-mode rules. Implemented on `feature/t6-motion-sound` stacked on `fix/body-2d-map`; review and any public/patch release remain separate owner decisions. | Review branch; no release | Approver + Router + Coder |
| **D-74** | v1.4.0 production release of T6 + 2D body-map revert | **Owner-approved 2027-01-01:** after reviewing the implementation and review build, the owner directed "push a deploy to production when done." Authorized: release T6 launch/ambient/shimmer/wipe/sound plus the D-72 2D body-map revert as v1.4.0 (1.4.0+19), merge the release branch to main, push main and tag v1.4.0, and run the production workflow. **Outcome:** published 2027-01-01 as v1.4.0 from main merge/tag commit `6ff5710`, workflow run `53187277329`, artifact SHA-256 `9d44b766…4bf1`. Independent Tester review and audible sound/silent-mode/perf checks were not completed before this owner direction and remain documented follow-ups; owner API 34 production data was not modified by the release step. | v1.4.0 production release (published) | Approver + Router + Coder |
| **D-75** | v1.4.1 animation-flicker hotfix | **Owner-directed 2027-01-01:** "the animations flicker and are not smooth fix this and deploy hotfix." Authorized a v1.4.1+20 production hotfix containing the shared frame-player stability/gapless/prefetch fix and related regression tests; no schema, account, permission, network, or data changes. Independent Tester review and audible/silent-mode/perf follow-ups from v1.4.0 remain documented. | v1.4.1 production hotfix | Approver + Router + Coder. **Outcome:** published 2027-01-01, artifact SHA-256 `595ed3f4…91be`, workflow run `53212701794`. |
| **D-76** | Navigation/tab rework (research-driven floating shell) | **Owner-directed 2027-01-01:** “rework the tabs and navigation do app research on most effective navigation and ui, pull inspiration from this 8 libraries…” Research: Apple HIG tab bars, UXPin mobile navigation, Oura, AffectUI segmented control/tooltip, Devault component corpus, HorizonX, EvilCharts, beUI tabs, React Bits Dock/Pill Nav/Bubble Menu, Magic UI restraint guidance (eighth library link truncated at “magi…”). Implemented: four-destination floating dock with gliding pill; Profile moved to top-bar avatar; separate quick-log bubble + progressive bottom sheet; animated Training segment tabs; T6 tab wipe/sound retained; no new dependencies, permissions, schema, or network. On `feature/navigation-rework`; merged to main and released as v1.5.0 under D-77. | Shipped in v1.5.0 (D-77) | Planner/Coder + Approver review |
| **D-77** | v1.5.0 production release of navigation/tab rework | **Owner-directed 2027-01-01:** “make next production release.” Authorized releasing the D-76 navigation/tab rework as v1.5.0 (1.5.0+21) by merging the feature branch to main, tagging v1.5.0, pushing main/develop/tag, and running the production workflow. No schema, account, permission, network, or data changes; production retains zero INTERNET. | Published 2027-01-01 as v1.5.0 | Approver + Router + Coder. **Outcome:** tag `v1.5.0` → merge commit `4e756bf`; production workflow run `53221719366` success; release asset 140,973,483 bytes, SHA-256 `7be71f5d…8352`. |
| **D-78** | Home timeline/lazy revision and 3D accessories | **Owner-directed 2027-01-01:** fix the tab transition; lazy-load components with animation; research and redesign the Home previews with last-5 ledger/log timelines; make the monkey accessories 3D. Implemented on `feature/home-timeline-revision` with lazy tab/training/Home-section boundaries, live ledger + lazy local-log hub, full timeline pages, and Blender-rendered tinted accessory layers. No schema, permission, or network change. Shipped in v1.6.0 (D-81). | Shipped in v1.6.0 (D-81) | Approver + Router + Coder |
| **D-79** | Loading-loop v2 activation | **Owner-directed 2027-01-01:** implement the new animations from the consolidated 3D Visual & Motion Package handoff. Audit found T1/T2/T4/T5/T6 and the offline sound library already integrated; T3 body atlas stays reverted under D-72. Added loading loop v2 (48 frames), activated by owner release-scope selection under the F-036 interactive-motion extension. Loading v2 is the v1.6.0 default; v1 remains packaged behind `ZEN_LOADING_V2=false`. | Shipped in v1.6.0 (D-81) | Approver + Coder |
| **D-80** | Home shared exercise room button | **Owner-directed 2027-01-01:** add the shared exercise room as its own button. Added a dedicated full-width "Shared exercise room" action in Home's Today quick actions, opening the existing local-only Bluetooth room; the Training > Log Shared workout entry remains. Shipped in v1.6.0 (D-81). | Shipped in v1.6.0 (D-81) | Approver + Coder |
| **D-81** | v1.6.0 production release | **Owner-directed 2027-01-01:** “publish release.” Release-scope confirmation selected **Enable loading v2 by default**. Authorized: bump to 1.6.0+22; merge the release candidate to main; tag v1.6.0; push main/develop/tag; run and verify the production workflow. Includes D-78 Home timeline/lazy + 3D accessories, D-79 loading v2 under F-036, D-80 Home shared-room button, and all v1.5.0 and earlier behavior; no schema/permission/network changes. **Outcome:** main merge `823d079`; tag `v1.6.0`; workflow run `53241488678` success; asset 153,362,346 bytes, SHA-256 `b5131364…65d9`. | Published 2027-01-01 as v1.6.0 | Approver + Router + Coder |

### 6.1 Approved features (F-011–F-019; PF-001–PF-009 aliases)

**Approved 2026-12-29.** Production code uses the assigned F IDs; PF labels are retained below and
in history as proposal aliases. F-014 remains inactive because D-09 resolved "no runtime import
now" and aggregate-only P1.7. D-37 reserves the supplied journal as the first-profile source and
D-39 approves the mapped JSON as public bundled starter data; general runtime import is still not
activated. D-38 adds only a review-gate local JSON import into app support storage. **Update
(2026-12-30, D-50):** F-014 is reactivated only for the explicit production owner import (P2.14);
the historical D-09 rule and all other imported-history exclusions remain in force for every other
path. F-015–F-019 implement the confirmed analytics/exercise-science scope.

| ID | Feature | Owner | Acceptance criteria | Spec source |
|---|---|---|---|---|
| **F-011** (PF-001) | Hydration tracking | Coder | One-tap +1 cup, configurable cup volume and daily target, local progress, day-boundary behavior | §3.6 |
| **F-012** (PF-002) | User profile, onboarding, and settings | Coder | Local profile, personal sleep target range, water target/cup volume, weight unit, edit/reset settings; no network | §3.5–3.7, §7 |
| **F-013** (PF-003) | Goals and progress views | Coder | Goal CRUD (habit/trend/balance), weekly/monthly progress, radar/heatmap composition, goal period rollover | §3.7 |
| **F-014** (PF-004) | Initial workout-history bootstrap | Coder (import); Data Analyst (data spike) | Optional local import of normalized history; manual review; no raw PDF in repo; no automatic coins/milestones without approval. **D-50 owner-scoped reactivation (P2.14):** production local file-picker import of the owner's preview JSON with explicit preview/confirmation; owner-authorized imported dated sessions earn D-07 workout rewards and ledger streak; ordinary imported/starter history, weekly/milestone/avatar effects remain excluded; no schema change | Approver-supplied `Workout.pdf`; D-50/P2.14 |
| **F-015** (PF-005) | Local analytics and trend engine | Data Analyst | Deterministic local aggregates/trends/improvement over explicit actions (including approved local UI events); metric + window + baseline + coverage + action refs; all selected metrics; read-only/no network; no duplicate domain formulas; baseline trend report for first profile | [ANALYTICS.md](ANALYTICS.md) |
| **F-016** (PF-006) | Action-linked insight cards | Coder | Inline cards + weekly recap; metric, window, current vs baseline, coverage, tappable contributing actions; local copy keys; no causal/medical language; unknown/insufficient states | [ANALYTICS.md](ANALYTICS.md) |
| **F-017** (PF-007) | Exercise Science Wiki, taxonomy, and veracity registry | Exercise Scientist (content/rubric) + Design (naming/summaries) | Local EN/ES wiki for all **897 reference exercises**, 24 groups, 63 canonical muscle/region entries, equipment families/subtypes, and terms; anatomical + colloquial names; readable summaries; equipment variants; body areas; compound/isolation classes; claim-level E1–E4 grades + 1 journal + 1 institutional source per supported claim, provenance/review dates; hotlink term registry; no app network/medical advice | [EXERCISE_WIKI.md](EXERCISE_WIKI.md); D-22–D-30 |
| **F-018** (PF-008) | Exercise wiki/hotlink and classification UI | Coder | Local EN/ES wiki sheets; curated term-ID/alias hotlinks from app copy; equipment-family color + labels/icons/shapes for class/body area/block/evidence; filters/search; citations/attribution; offline-readable; explicit browser handoff per D-23 without app `INTERNET` | [EXERCISE_WIKI.md](EXERCISE_WIKI.md); D-22–D-30 |
| **F-019** (PF-009) | Workout blocks and load logging | Coder | Straight sets, supersets, circuits; target/actual sets, reps, load value/unit, RPE; validation and coherent UI; exercise class remains distinct from block format; training load allowed while body weight stays trend-only | [EXERCISE_WIKI.md](EXERCISE_WIKI.md) §3.3; D-27 |

**Why these are needed:** without F-011/F-012/F-013, Phase 2 cannot implement water, user targets,
or goals while obeying P-004 (every change must reference a Feature/Bug ID). F-014 remains inactive
per D-09 (aggregate-only P1.7; no runtime import). F-015/F-016 give the Data Analyst a feature path
for user-action-linked aggregation, trends, and improvement. F-017–F-019 give the Exercise
Scientist and Coder a feature path for the localized wiki, exercise taxonomy,
evidence/veracity, hotlinks, color-coded labels, and structured workouts.

---

## 7. Branch, PR, and merge workflow

- `main`: protected. Release-only. Only the Approver merges; tag only after P4.3.
- `develop`: integration branch. Created from `main` at Phase 1 start.
- Phase 1: reviewed branches may merge to `develop` incrementally. Its Approver checkpoint was
  **signed off on 2026-12-30**; Phase 2 is authorized.
- Phase 2: each task works on its listed branch off `develop`. Branches stay unmerged until P3
  sign-off. Initial Wave A dispatch is P2.0 (`feature/profile-onboarding`) and P2.10
  (`feature/analytics-engine`); P2.1–P2.3 are Wave A follow-ups after the shell baseline. The
  Tester may create a throwaway `test/integration-phase-2` branch that merges the Phase 2 branches
  for combined test runs; this branch is not `develop`.
- Phase 3: CI must pass; coverage report and defect status recorded. Any blocking bug reverts the
  affected feature to `in_progress`.
- Phase 4: Approver merges Phase 2 branches into `develop`, reruns CI, builds release, verifies the
  manifest, then merges `develop` to `main` and tags.
- PR requirements: linked Issue, Feature/Bug ID, summary, test results, UI screenshots/recording,
  Approver sign-off. Template is created in P1.6.
- **Approval review handoff (P-017):** before asking the Approver to review any gate, branch, or
  task, install and leave open a current review build on the running emulator; include the
  branch/commit, build, and the screen/tab to inspect. A docs-only review still requires an in-app
  review view. Do not request review from an old build or without a build; stop and report a
  blocker instead.
- CI pinned to Flutter 3.41.9 / JDK 17; no CI-generated personal data.

---

## 8. Phase gates

| Gate | Criteria | Authority |
|---|---|---|
| **P0.2 fail-fast** | `kvm` group active, `/dev/kvm` r/w after HOST-1 | Infra; stop/escalate if failed |
| **Phase 0 sign-off** | P0.1–P0.7 verified; P0.8 files complete; ENV resolved versions recorded; no feature code | Approver |
| **Phase 1 sign-off** | **Signed off 2026-12-30** (P1.9 schema v2 + full P1.12 dataset accepted; Phase 2 authorized). Design (avatar/colors/muscle layers/quotes/exercise taxonomy visual system), schema, interfaces, CI, analytics contract, exercise wiki/veracity dataset, profile spike, scoring decisions, resolved D-13–D-30 (where applicable), and PF approvals. Outstanding: P1.6 remote protection, P1.8 legal/credit/Spanish, P2.12 runtime/seeding; no production seed or stable release | Approver |
| **Phase 3 sign-off** | Tests pass; ≥70% core logic coverage; analytics totals reconciled; citations/veracity/wiki/hotlinks/color+label/workout-block checks pass; local UI-event privacy checks pass; no blocking bugs; test report reviewed | Approver |
| **Release** | P4.1 develop green; release APK builds; manifest has zero INTERNET permission; P4.4 complete | Approver |

---

## 9. Current queue after the Phase 1 checkpoint

1. Phase 0 and Phase 1 checkpoints are signed off (2026-12-29 and 2026-12-30); Phase 2 is
   authorized.
2. Initial Wave A dispatch is **P2.0** (`feature/profile-onboarding`) and **P2.10**
   (`feature/analytics-engine`); **P2.1–P2.3** are Wave A follow-ups after the shell baseline.
3. All Phase 2 branches start from `develop` and remain unmerged until the Phase 3 checkpoint;
   General P2.9/F-014 remains deferred by D-09; the explicit owner-scoped P2.14 import is
   authorized under D-50.
4. Keep outstanding gates explicit: P1.6 remote branch protection, P1.8 legal/credit and Spanish
   localization, and P2.12 runtime search/hotlink UI and production seeding. No production data
   seeding or stable production release is authorized.
5. The latest signed review build is `review-0104c92`; the next signed review build is pending
   publication. Follow P-017/P-018 for any review handoff.

The Router should follow [EXECUTION_ORDER.md](EXECUTION_ORDER.md) for the numbered queue and
[PHASE1_CHECKPOINT.md](PHASE1_CHECKPOINT.md) for the accepted checkpoint record.
