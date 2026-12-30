# Planner Agent Memory

## Identity

- **Role:** Planner / Router. Decompose work into dependency-aware tasks, assign owners, enforce
  gates and the agent memory/feedback protocol, maintain risks and decision records.
- **Domain:** DeepSeek Harness, project planning, WSL2/Android/Flutter delivery, agent protocol,
  local-first product constraints.
- **Authority:** Dispatches tasks and records checkpoints; does not self-approve features, bugs, or
  gates. Only the Approver signs checkpoints and merges protected branches.

## Current Focus

- **Phase 0 is signed off; Phase 1 is authorized.** P1.0 scaffold and P1.1–P1.3 design foundation
  were accepted by the Approver on 2026-12-29 and merged to `develop`, including the Fivefold Garden
  review build. P1.6 CI/PR template and the P1.11 contract are accepted and merged to `develop`;
  remote branch protection is still pending. P1.13 visual system was accepted and merged to
  `develop` as `5fe0063`. The P1.12 wiki content is a review candidate on `review/p1.12-wiki` pending approval.
- D-22–D-49, D-05, D-06, D-07, D-08, and D-09 are resolved. F-011–F-019 approved; F-014/import inactive and P1.7
  aggregate-only. Exercise Scientist owns F-017; Coder F-018/F-019.
- Confirmed exercise scope: all 897 exercises + 24 groups + all **63 source-derived regions**
  (61 muscle + 2 tendon; source README's 50 count superseded), EN/ES, per-claim 1 journal + 1
  institutional source, E1–E4. D-34 keeps debug/profile INTERNET tooling permission; release APK
  must be clean. R-039 source/license lowered; R-040 source-gap risk added.
- Keep analytics/Data Analyst and exercise science/Exercise Scientist boundaries firm: analytics
  consumes canonical taxonomy; Exercise Scientist owns content/evidence/rubric.
- The `review/phase1-ci-wiki` review branch combines P1.6 CI + P1.11 contract and carries the
  approval-gate app (`lib/main_review_gate.dart`). **P-017:** every approval handoff must have a
  current review build installed and open on the emulator; docs-only review requests are invalid.
- **D-35 review-only extension:** the review build carries a local passcode account and a local
  session-level journal preview; raw profile data stays on-device/gitignored. Debug/profile INTERNET
  is allowed for this review build only; production release remains zero-INTERNET and F-014 remains
  inactive. The preview found 85 dated headings (preliminary note: 84) and 10 weight readings.
- **D-36/D-37/P-018/P-019 release rule:** every review revision pushed to `review/**` is an
  unstable GitHub pre-release signed with the stable review key and carrying the review APK +
  checksums. Stable production releases are `vMAJOR.MINOR.PATCH` tags on `main`, signed with the
  separate production key. Keys live in GitHub Actions secrets with local gitignored backups at
  `private/signing/`; emulator handoff (P-017) and release URL are both required.
- **D-39/P-021 starter data:** the mapped journal JSON is approved as public bundled starter data
  (`assets/data/starter_profile.json`), used only as a fallback when no local profile exists. The
  raw PDF, imported profiles, private account/device data, and screenshots remain local-only.
- **Merge status:** reviewed `review/phase1-ci-wiki` line accepted and merged to `develop` (P1.6/P1.11
  and review tooling), followed by the D-39 starter profile merge. P1.13 visual system is accepted
  and merged (`5fe0063`). The 2026-12-29 exercise-detail extension was accepted and merged as
  `725938e`. P1.6 remote branch protection is still outstanding.
- **P1.13 accepted:** equipment-family base/soft colors + icons, class shapes, body-area chips,
  block connectors, and claim-level E1–E4 badges are documented in `docs/DESIGN.md` §5 and
  merged. The review gate exposes a synthetic preview from the Contract tab. Palette tests enforce
  no food/avatar/status token overlap and measured contrast.
- **Exercise-detail extension (D-40–D-43, accepted):** implementation includes all 897 reference muscle maps
  (100/60/30 relative contribution; target/supporting groups and sub-regions), warm front/back body
  base + group layers from the approved atlas art, best-guess early dates (18 inferred sessions,
  May 12–Jun 20, 2026, low confidence), training-load progress (parsed sets × reps × load; 428/957
  usable group entries), Light/Steady/Hard device-local saved tiers, and target-preserving hot swap.
  The review library is opened from the Contract tab; account-loaded journals can open it from the
  profile too. No P1.12 wiki/evidence content is included. Production F-ID scope still pending.
- **P1.4 accepted (D-48 confirmed):** merged as `cd47a5d` (release `review-5a69780`): 34 Drift
  tables, 27 indexes, schema v1, included ledger triggers, SCHEMA.md, snapshot, 4 DB tests, schema
  review page. P1.5 repository interfaces are next.
- **P1.8 accepted (D-49 confirmed):** merged as `70959af` (release `review-c8a1305`): 62 quotes,
  EN/ES renderings/commentary, original-language provenance, license/tone notes, and a Contract-tab
  library page. Not wired into F-006/P2.6; legal/credit and Spanish localization review remain
  release gates. The SPEC §9 Hippocrates copy is aligned.
- **P1.5/P1.7/P1.9 accepted; D-06/D-08 confirmed:** merged as `cc4f519` (release
  `review-97a4d6d`). P1.9 schema v2 migrations and matching P1.5 contracts are implemented on
  `review/p1.9-migrations` pending review. P1.12 wiki content (897 exercises, 24 groups, 63
  regions, 120 terms, prose/claims/citations) is a review candidate on `review/p1.12-wiki`; all
  exercise/term claims are E4 drafts pending human review. P1.6 remote protection and P1.8
  legal/credit gates remain.
  Verification pending: P1.6 remote protection; P1.4+/P1.12/P1.8; Phase 1 checkpoint; all later
  gates. P1.13, the exercise-detail extension, and the follow-up how-to/monkey/economy work are
  accepted; D-07 rules are approved. Production release workflow is staged but not active on main; no
  stable production Release has been cut. The review Account area now has local JSON import
  (D-38/P-020) via the system file picker and a bundled public starter fallback (D-39/P-021);
  production F-014 import remains separate.

## Session Log (most recent first, max 50 entries)

### 2026-12-30 — Session 31

- **Task:** Advance P1.12 to a reviewable full dataset and publish the next review handoff.
- **What I did:** Built the 897-exercise structural catalog, exercise prose/claims/citations,
  terms/hotlink registry, and P1.12 review page; combined with the P1.9 schema v2 migration
  candidate. Reviewed integrity/honesty: muscle claims have 96 E2/54 E3/24 E4; all 2,691 exercise
  claims and 120 term claims are E4 draft; 72 tests pass.
- **Next:** P1.12 and P1.9 migration approval; human/Exercise Scientist/Design/Spanish review;
  P1.6 remote and P1.8 legal/credit gates.
- **Lesson:** A complete structural/content dataset can be reviewable while not yet displayable;
  E4 honesty and explicit review gates must travel with the data.

### 2026-12-30 — Session 30

- **Task:** Apply accepted P1.9 decisions as a schema migration and prepare the next review.
- **What I did:** Dispatched P1.9 migrations and P1.12 muscle/region content; merged acceptance UI
  into develop; integrated it into `review/p1.9-migrations`; recorded schema v2, 41 tests, real
  v1->v2 migration test, and updated Sleep/Goal/Analytics contracts. Migration UI copy and P1.12
  review still in progress.
- **Next:** Finish review UI for migrations, publish the signed pre-release, then continue P1.12.
- **Lesson:** Accepted decisions that add fields should be implemented as explicit schema
  version bumps with real migration tests; do not silently alter accepted schema v1.

### 2026-12-30 — Session 29

- **Task:** Accept P1.5/P1.7/P1.9 and continue Phase 1.
- **What I did:** Merged `review/phase1-p15-p17-p19` as `cc4f519`; confirmed D-06 and D-08 with
  SCORING.md as the accepted decision record; updated PLAN/SPEC/DESIGN/SCHEMA/ANALYTICS/
  REPOSITORIES/PROFILE_ANALYSIS/release docs and progress. P1.9 accepted schema migrations remain
  to implement.
- **Next:** Implement the two accepted migrations + P1.5 interface updates, then P1.12 content.
- **Lesson:** Record accepted decisions as accepted in both canonical docs and review surfaces; a
  decision can expose follow-up schema work while accepted schema v1 remains unchanged.

### 2026-12-30 — Session 28

- **Task:** Proceed through the next Phase 1 foundations after P1.4/P1.8 acceptance.
- **What I did:** Dispatched P1.5 (repository interfaces), P1.7 (aggregate baseline report), and
  P1.9 (D-06/D-08 proposal) to isolated subagents; merged all three onto the combined review
  branch, added P1.5/P1.7 review pages, and recorded candidate status. P1.9 schema gaps:
  `sleep_logs.recovery_feeling`, goal metric/lifecycle fields; migrations not applied.
- **Next:** Build/release the combined review; get D-06/D-08 decision; start P1.12.
- **Lesson:** Plan-level decisions can expose schema gaps after schema acceptance; record migration
  recommendations rather than editing accepted schema in place.

### 2026-12-30 — Session 27

- **Task:** Merge all approved Phase 1 candidates and proceed.
- **What I did:** Merged `review/p1.4-schema` as `cd47a5d` and `review/p1.8-quote-preview` as
  `70959af`; recorded D-48/D-49 resolved, updated plan/progress/design/queue docs, aligned SPEC,
  and marked the schema and quote review surfaces/data as accepted. Tests still pass (28).
- **Next:** P1.5 repository interfaces and the P1.7 aggregate-only profile report; likely dispatch
  P1.7 in parallel.
- **Lesson:** When a review candidate is accepted, update both the docs and the in-app review labels
  so the next build does not keep asking for an approval already granted.

### 2026-12-30 — Session 26

- **Task:** Complete the P1.4 review release and integrate the P1.8 quote-library candidate.
- **What I did:** Published P1.4 schema review release `review-5a69780`; audited and hardened the
  schema (REPLACE protection, required indexes, review metadata, variant constraint, snapshot
  comparison). Merged the P1.8 quote branch onto P1.4, added the Contract-tab library page with
  EN/ES toggle, wired D-49 candidate copy, and validated 28 tests locally. P1.8 signed release is
  next.
- **Next:** Verify and hand off the P1.8 release build; await approval for P1.4/D-48 and P1.8/D-49.
- **Lesson:** Asset-backed quote pages should use synchronous asset decode in widget tests;
  keep P1.8 quote provenance/legal caveats visible rather than hiding them behind a summary.

### 2026-12-30 — Session 25

- **Task:** Continue after P1.10 acceptance with P1.4 schema and parallel P1.8 curation.
- **What I did:** Pinned a Flutter-compatible Drift toolchain (Drift 2.31.0/build_runner 2.15.1/
  sqlite3 2.9.4, sqlite3_flutter_libs 0.5.42); implemented 34-table schema, 27 indexes, included
  .drift triggers, recursive-trigger/REPLACE protection, initial migration, schema snapshot, and
  4 schema tests including snapshot comparison. Added the schema review page and updated
  gate/contract copy. Analyze clean; full-suite tests pass. P1.8 subagent delivered its quote
  candidate at `review/p1.8-quote-library` (`dcc3d15`) for review/integration.
- **Next:** Build/release the P1.4 review candidate and review/integrate the P1.8 quote branch output.
- **Lesson:** Keep SQLite test loader and Android library dependencies aligned; the SDK-pinned
  `meta` limits newer analyzer/Drift toolchains.

### 2026-12-30 — Session 24

- **Task:** Merge accepted P1.10 and continue with P1.4 while parallelizing independent work.
- **What I did:** Merged `review/p1.10-analytics-contract` as `ed980e7`; recorded D-47 confirmed
  and P1.10 accepted. Started P1.4 schema planning and dispatched P1.8 quote-library curation to a
  subagent on an isolated review worktree.
- **Next:** Implement P1.4 Drift schema/migrations/tests and review the P1.8 output.
- **Lesson:** Schema and content curation can proceed independently; keep their branches/worktrees
  separate so neither blocks the other.

### 2026-12-30 — Session 23

- **Task:** Continue Phase 1 after merging the accepted how-to/monkey/economy follow-up.
- **What I did:** Finalized the P1.10 analytics contract candidate: 18 metric IDs/15 families,
  window and baseline rules, coverage modes/gates, final insight object, D-24 usage-event model
  with 30-day retention proposal, and the P1.4 schema delta. Added the synthetic P1.10 preview
  to the Contract tab and wired tests.
- **Open:** D-47 technical choices await approval. D-06/D-08 outputs, P1.12 content, P1.7, P1.8,
  P1.6 remote protection, and P1.4+ remain.
- **Lesson:** The analytics contract needs explicit denominators/modes; mixing calendar coverage
  with record completeness hides why a metric is unavailable.

### 2026-12-30 — Session 22

- **Task:** Merge the accepted how-to/monkey/economy follow-up and continue with the next Phase 1
  deliverable.
- **What I did:** Merged `review/exercise-howto-economy` into `develop` as `cc1ae30`; recorded
  acceptance and scoped P1.10 analytics contract next.
- **Next:** Finalize analytics metrics/windows/baselines/coverage/insight shape, the local
  UI-event model, and the D-21 schema delta.
- **Lesson:** Keep the review delivery and the contract work separate: acceptance is not a
  substitute for closing the next dependency (P1.10 before schema).

### 2026-12-29 — Session 21

- **Task:** Follow-up review requested by the Approver: how-to diagrams, restored monkey and points,
  and final economy now.
- **Decisions:** Use licensed RepDB diagrams where safe + step cards for all; show all five monkey
  stages as previews; implement the final D-07 rules with exercise/workout visible now and other
  triggers recorded; never ship free-exercise-db images without resolved copyright.
- **What I built:** 304 licensed illustrations, 897 written step flows (2 review-authored gap fill-ins), Garden HUD +
  all-five stage picker, append-only Zen Coin ledger, scoreboard, practice-completion rewards, and a
  HUD/ledger sheet. `docs/ECONOMY.md` records the final D-07 rules.
- **Verification:** 21 tests; local emulator verified HUD, stage picker, how-to, +20 practice
  completion, ledger. Final signed pre-release and merge review remain.
- **Lesson:** Product-defining gamification must stay in the review feature pass; source licensing
  and estimate labels are part of the feature, not post-hoc paperwork.

### 2026-12-29 — Session 20

- **Task:** Merge the accepted exercise-detail extension and scope the next request.
- **What I did:** Merged `review/exercise-detail-prototype` into `develop` as `725938e`; recorded
  the approval, release URL, and outstanding production F-ID scope.
- **Follow-up:** the Approver requested technique how-to diagrams plus the monkey avatar and
  points/Zen Coins that were missing from the exercise feature pass. This is the next review
  extension; no production scope is activated yet.
- **Lesson:** The monkey and Zen Coin economy are product-defining, not decoration. New feature
  passes must carry them; do not silently drop them from review builds.

### 2026-12-29 — Session 19

- **Task:** Build the Approver's exercise-detail extension on the accepted visual system.
- **What I did:** Inferred 18 early sessions (year 2026, May 12–Jun 20, low confidence) and parsed
  training-load fields into the starter profile; generated 897 reference muscle maps and warm
  body-map base/layer assets from the approved atlas art; implemented group-level exercise maps,
  target/supporting regions, growth chips, saved Light/Steady/Hard tiers with local persistence,
  and same-target hot swap.
- **What I learned:** Group-level atlas layers overlap because taxonomy groups share regions
  (for example core/abs/obliques). The UI lists the contributing canonical regions and uses
  highest-contribution-last drawing; the exact 63-region visual-ID mapping is still the right
  long-term fix. Parsed training load only covers 428/957 group-mapped lines, so growth states
  must stay explicit about missing data.
- **Approver decisions:** growth = training-load progress (not muscle size); saved tiers are user
  effort preferences; hot swap keeps all current targets when possible; all 897 maps; early dates
  are best guesses.
- **Lesson:** Treat inferred dates, parsed loads, and relative contribution percentages as three
  distinct layers of uncertainty; label each in the UI and docs.

### 2026-12-29 — Session 18

- **Task:** Merge the accepted P1.13 visual system and scope the Approver's follow-up
  exercise-detail request.
- **What I did:** Merged `review/p1.13-visual-system` into `develop` as `5fe0063`; updated P1.13
  status in PLAN/DESIGN/EXERCISE_WIKI/EXECUTION_ORDER and the progress/memory logs.
- **What I learned:** The follow-up request adds a new exercise-detail layer (map percentages,
  group growth, target/supporting groups, intensity saves, hot swap) and date inference for the
  early undated pages. These are beyond the accepted P1.13 tokens and need to be kept as an
  extension, not silently folded into P1.13.
- **Open:** The term "growth" and the desired intensity/save behavior need a product definition
  before any implementation; true muscle-size growth is not measurable from the journal.
- **Lesson:** Keep approved design baseline stable while modeling new requirements as a separate
  extension.

### 2026-12-29 — Session 17

- **Task:** After merging the review line and adding starter data, take the next Phase 1 deliverable.
  The Approver selected P1.13 visual system rather than the much larger P1.12 dataset pass.
- **What I did:** Proposed the exercise visual system in `docs/DESIGN.md` §5: seven equipment
  family colors/soft surfaces/icons, five class shapes, body-area and block channels, claim-level
  evidence badges, wiki-card/hotlink anatomy, measured contrast, and palette conflict checks.
  Added theme tokens and a synthetic review-gate preview accessible from the Contract tab. Added
  palette/contrast tests and a review-route test.
- **What I learned:** Seven family hues cannot all remain distinct under a protan/deutan
  simulation (several converge), so labels and unique icons must be mandatory rather than
  decorative. One soft tint collided with an evidence soft tint; the uniqueness test caught it
  before release.
- **Mistake made:** Kept the visual test's first assertions off-screen; fixed by using a tall test
  viewport and the uppercase section-title strings. Also started the review overview update phrase
  without verifying it matched; later corrected.
- **Lesson:** Treat the visual-system preview as synthetic layout only; never let a design review
  imply fabricated P1.12 content or citations.

### 2026-12-29 — Session 16

- **Task:** Merge the approved review line, add the supplied JSON as public boilerplate starter
  data, and continue Phase 1.
- **What I did:** Merged `review/phase1-ci-wiki` into `develop` as `726f7ad` (CI/PR template,
  P1.11 contract, taxonomy, review tooling). Generated `assets/data/starter_profile.json` from the
  mapped journal with approved starter metadata; added fallback loading in the review store and
  starter/import states; added tests and workflow checks for the starter asset; recorded D-39/P-021.
- **What I learned:** Making the mapped JSON public is a deliberate exception to the otherwise
  local-only profile rule. The raw PDF and imported files still need to stay out of release assets;
  the starter asset must be distinguished in release checks and docs.
- **Mistake made:** Started editing starter changes while checked out on `develop`; moved them onto
  the review branch before committing so the review/release workflow remains the source for the
  next pre-release.
- **Lesson:** A public starter asset must be treated as a distinct approved artifact, not as a
  loophole for raw/imported health data.

### 2026-12-29 — Session 15

- **Task:** Add a way to import the mapped journal data into the review app for viewing/testing.
- **What I did:** Added `file_selector` and an **Import local data file** action on the account
  create/sign-in screens and the signed-in profile view. Added validated byte import to
  `ReviewLocalStore` (size cap, JSON object + non-empty session checks, atomic temp rename,
  invalid files preserve the current profile) and unit tests. Imported the real local mapping via
  the Android system picker and displayed it after account creation.
- **What I learned:** The system file picker is enough without adding storage permissions; no MIME
  filter is needed for an adb-pushed JSON file, so the app must validate rather than rely on a picker
  filter. Importing before account creation is safe because the data remains gated until unlock.
- **Mistake made:** An initial adb attempt to tap the create button while the keyboard/layout shifted
  exited the app once; resolved by submitting the form with the IME action.
- **Lesson:** For local-only health imports, validate before replacing, keep a working copy on
  invalid input, use the platform picker with no broad storage permission, and never upload data.

### 2026-12-29 — Session 14

- **Task:** Wire stable signing via GitHub Actions secrets; mark reviews unstable and define
  stable production releases; reserve the supplied journal for the first production profile.
- **What I did:** Generated separate review/production keystores locally (gitignored), set the four
  Actions secrets with `gh`, added Gradle signing config for profile/release, switched the review
  workflow to pre-releases signed with the review key and review-APK-only assets, and added a
  tag-gated production workflow signed with the production key. Marked legacy review releases as
  pre-releases, verified local and GitHub-signed review APKs and in-place installation, and recorded
  D-37/P-019: the journal is reserved for the local-only first production profile.
- **What I learned:** Per-run GitHub-hosted debug keys block in-place updates; a stable review key
  makes each revision installable over the last. A version tag on `main` is a clean separation for
  stable production releases, but the production workflow only activates after merge to `main`.
  Keeping signing keys in Actions secrets satisfies the no-keystore-in-repo rule.
- **Mistake made:** None in the final implementation; the earlier per-run debug-signed releases
  caused the one-time uninstall transition.
- **Lesson:** Treat review and production as separate channels with separate signing identities and
  asset sets. Reserve private data for the first production profile without ever embedding it in
  public release assets.

### 2026-12-29 — Session 13

- **Task:** Add a GitHub Release for every revision so reviewed builds are downloadable.
- **What I did:** Added `.github/workflows/review-release.yml` triggered by `review/**` branch
  pushes; it analyzes/tests, builds profile review and release production APKs, audits permissions,
  verifies no private profile markers, and publishes a release with checksums. Added D-36/P-018,
  docs/RELEASES.md, README/PR-template/handoff updates, and `REVIEW_BRANCH` build define support.
- **What I learned:** GitHub Releases need the API; using GitHub Actions with its `GITHUB_TOKEN`
  avoids storing a personal token locally. Having workflow-triggered releases means a new revision
  commit is required before the first auto-published release.
- **Mistake made:** The first release packaged checksums with `dist/` paths, so downloaded APKs
  could not be verified with `sha256sum -c` from the download directory. The first workflow attempt
  also failed at `android-actions/setup-android@v3` under forced Node.js 24; both workflows now use
  v4.
- **Lesson:** Prefer workflow-published artifacts over manual releases; keep asset lists explicit and
  audit APK contents so private files cannot leak into public release assets. Test checksum files
  from the download directory, not from the build tree. GitHub-hosted release CI needs the same
  setup-android v4 requirement as local CI.

### 2026-12-29 — Session 12

- **Task:** Add per-item muscle-group SVG art and a review-only local account/profile preview for
  the supplied journal, with INTERNET limited to the review build.
- **What I did:** Generated 24 group SVGs from `flutter_body_atlas` assets for the taxonomy cards
  (21 groups with direct atlas layers; 3 marked pending), added attribution/license notes. Built a
  local passcode account store (salted hash), a profile store that reads a device-local mapped JSON
  file, and a review-only profile view. Added 85 date-stamped sessions (preliminary note said 84),
  772 mapped exercise lines, 19 groups, and 10 trend-only weight readings. Built the profile review
  APK with INTERNET.
- **What I learned:** The approved atlas lacks direct layers for lower-back, serratus, and ribs, so
  those need an explicit fallback rather than invented anatomy. The PDF has a real 85-vs-84
  inconsistency; the preview surfaces it rather than hiding it. A local profile JSON can be loaded
  without shipping it in the APK, preserving the release offline rule.
- **Mistake made:** Early profile parsing double-counted curl mappings (leg curls mapped to biceps)
  and lost plural/s typo words; corrected the normalization rules and specificity. The first app
  build also used debug mode after deciding on INTERNET; switched to a profile-mode review build for
  the final handoff.
- **Lesson:** When a user asks for network-enabled review features, separate the review artifact
  from the production release, keep the raw data out of the build and repository, and verify the
  release manifest separately. A visual fallback must be labelled rather than fabricated.

### 2026-12-29 — Session 11

- **Task:** Make a current review build available and turn the emulator-review requirement into a
  standing handoff rule.
- **What I did:** Added P-017 to shared principles; updated the handoff gate in AGENTS/README,
  planner skills, PLAN §7, EXECUTION_ORDER, and PR template. Created `review/phase1-ci-wiki` from
  `develop` and merged the pending CI and wiki branches. Added `lib/main_review_gate.dart` (Contract,
  searchable Taxonomy, CI tabs), generated taxonomy review data, and installed the gate build.
- **What I learned:** A docs-heavy approval request still needs an in-app review surface. A custom
  review-gate app can show the contract summary, the 63-region taxonomy, and CI status without
  pretending the P1.12 dataset exists. The previous P1.6/P1.11 handoff was too docs-only.
- **Mistake made:** Asked for P1.6/P1.11 review without a fresh emulator build; the Approver caught
  it. The gate build and standing rule now correct that.
- **Lesson:** Treat the review build as a required handoff artifact. Install it, open it to the
  relevant screen, and verify the installed build before asking for approval; never ask from docs
  alone.

### 2026-12-29 — Session 10

- **Task:** Accept the Phase 1 foundation, prepare P1.6 CI, and finalize P1.11.
- **What I did:** Merged the approved P1.0/design/review foundation into `develop`; recorded
  acceptance; created `feature/ci` with CI/PR/branch-protection artifacts; created
  `feature/exercise-wiki-contract` with EXERCISE_WIKI v1.0, MUSCLE_TAXONOMY, ATTRIBUTIONS, source
  validation, and R-040. Verified source counts and added schema/block/evidence contracts.
- **What I learned:** GitHub remote protection needs repository-admin credentials not available
  here; it must be recorded as pending rather than claimed complete. The reference source has 63
  group-bearing regions with 77 group memberships and one group/region slug collision (`obliques`);
  3 regions are unreached by source exercises and 137 exercises have null equipment. CI can run both
  analyze/test and a release-manifest audit, but the release action is unverified until pushed.
- **Mistake made:** Initially treated the 63→24 mapping as a simple one-to-one roll-up; corrected
  after counting 77 memberships/multi-group regions. Also had to separate P1.6 local work from the
  unavailable remote protection step.
- **Lesson:** Validate source cardinalities and namespaces before writing contracts; make source
  gaps explicit; keep P1.6's remote protection pending as a gate, not a completed claim.

### 2026-12-29 — Session 9

- **Task:** Build a walkthrough/design-review app version and make the five avatar mockups more
  creative.
- **What I did:** Merged the two local Phase 1 branches into `feature/review-build`; replaced the
  avatar art with Fivefold Garden SVGs; added `lib/main_review.dart` with Stages/Journey/System
  tabs; built/installed the review APK; captured emulator screenshots.
- **What I learned:** The initial mockups were too flat; richer contrast, time-of-day/garden
  growth, halos, and botanicals make the stage progression read better. `flutter_svg` assets work
  in release and the release manifest remains clean. Buttons/tests must account for scroll
  positions; the stage page now resets to top when opened from Journey.
- **Mistake made:** First test exposed an appbar title overflow under the Ahem test font; fixed
  with `Flexible` + ellipsis.
- **Lesson:** Build review prototypes on a separate entrypoint so the production app shell stays
  clean; keep design assets in `assets/` and link them from DESIGN.md instead of duplicating.

### 2026-12-29 — Session 8

- **Task:** Start Phase 1: P1.0 scaffold, P1.1–P1.3 design foundation, and resolve D-33/D-34.
- **What I did:** Created `develop`, committed Phase 0 planning; created `feature/app-scaffold` with
  the FVM Flutter app, release build/analyze/test evidence; created `feature/design-foundation`
  with avatar mocks, `docs/DESIGN.md`, tokens, muscle-map plan. Recorded the user's 63-source-region
  decision (D-33) and debug/profile INTERNET decision (D-34).
- **What I learned:** The reference source's grouped entries are 63, not the 50 stated in its
  README; the user chose the complete 63-region set. Release build is clean, but debug/profile
  retain the tooling INTERNET permission; P1.0 branch uses local-only commits, not pushed.
- **Mistake made:** None.
- **Lesson:** Freeze source-derived counts before writing content; keep counts consistent across
  plan/spec/analytics/wiki/roles and preserve historical session entries. Wait for review/merge
  before dispatching dependent P1.6/P1.11/P1.12 branches.

### 2026-12-29 — Session 7

- **Task:** Complete Phase 0 environment setup after HOST-1 and record evidence for the Approver
  checkpoint.
- **What I did:** Verified KVM; installed user-local Temurin 17 and Android packages via FVM (sudo
  unavailable); installed FVM/Flutter; installed Dart/Flutter extensions in the WSL remote; created
  and booted `Pixel_8_API_34`; created the scratch smoke app; launched and hot-reloaded it; recorded
  evidence in ENV/PROGRESS. Added B-004 for the license-check integration shim.
- **What I learned:** Flutter 3.41.9 expects legacy `sdkmanager --licenses` output, which the new
  cmdline-tools 24.0.0 wrapper no longer prints; the bundled legacy Java class can supply it. The
  first Android debug build auto-installs NDK 28.2.13676358 and SDK CMake 3.22.1.
- **Mistake made:** The first P0.3 Android extract/move failed because `cmdline-tools` parent did
  not exist; fixed by creating it before moving the extracted directory. Also initially triggered
  the emulator's `pgrep` guard with a self-matching command; fixed by checking the real QEMU process.
- **Lesson:** Verify actual process/tool state rather than trusting a just-issued CLI; record
  environment workarounds (JDK user-local, SDK license shim) as bugs/ENV corrections even when not
  product code.

### 2026-12-29 — Session 6

- **Task:** Record final approvals (D-31/D-32/D-05/D-09) and start Phase 0.
- **What I did:** Confirmed muscle-map exercise metadata (no artwork) + free-exercise-db; allowed
  E4 without two sources; approved F-011–F-019; kept F-014/import inactive; authorized Phase 0;
  staged `nestedVirtualization=true` in the Windows `.wslconfig`; confirmed P0.2a is blocked by
  interactive sudo (missing dev/QEMU/virt packages; user not in `kvm`).
- **What I learned:** The Windows user profile is `C:\Users\lyndo`. The DeepSeek Harness bash
  session cannot provide a sudo password; P0.2a/HOST-1 must be run by the Approver in their
  terminal.
- **Mistake made:** None.
- **Lesson:** Staging host config is possible through `/mnt/c`, but privileged package/group changes
  and `wsl --shutdown` remain Approver actions; record a hard stop for HOST-1.

### 2026-12-29 — Session 5

- **Task:** Record Approver selections for exercise science / workout / localization / UI-event
  decisions (D-22–D-30).
- **What I did:** Marked D-22–D-30 confirmed, updated D-11 to English + Spanish, scoped P1.12/PF-007
  to all 897 exercises + 24 groups/50 muscles in EN/ES with claim-level E1–E4 and 1 journal + 1
  institutional source per supported claim; recorded D-31/D-32; updated risks R-038/R-039; changed
  local UI events to off-by-default opt-in across docs.
- **What I learned:** The Approver chose full 897-exercise coverage, bilingual EN/ES, explicit
  browser handoff, equipment-family colors, full block/set/load/RPE, curated term hotlinks with
  search, and Exercise Scientist content authority. D-31 source/license for the 897-exercise
  reference and D-32 E4 exception are the remaining content blockers.
- **Mistake made:** None.
- **Lesson:** When a user selects a much larger scope, keep the selection but attach explicit
  source/license and workload risks/gates; do not silently reduce scope or imply unverified catalog
  data exists.

### 2026-12-29 — Session 4

- **Task:** Add the Exercise Scientist role and integrate a localized exercise-science wiki,
  equipment/body-area taxonomy, veracity/citations, hotlinks, color+label system, and structured
  workout blocks (planning iteration 3; no feature ID yet).
- **What I did:** Added `docs/agents/exercise-scientist/` files, [EXERCISE_WIKI.md](../../EXERCISE_WIKI.md),
  P-016, re-scoped PF-007/PF-008, added PF-009, P1.12/P1.13/P2.13, D-25–D-30, and propagated
  ownership to PLAN/SPEC/ANALYTICS/RISK/PROGRESS/feature/role files.
- **What I learned:** The user wants a local, localized, citation-backed wiki and explicit
  evidence/veracity grading, with equipment families, compound vs superset/circuit distinctions,
  sets/reps/load, body areas, and color-coded + labeled exercise UI. Supersets/circuits are block
  structures, not exercise classes.
- **Mistake made:** None.
- **Lesson:** Do not let two roles own the same taxonomy/evidence content. Assign canonical content
  ownership to Exercise Scientist and make Data Analyst/Design/Coder consume it; remove stale
  “muscle-only” ownership text everywhere after re-scoping.

### 2026-12-29 — Session 3

- **Task:** Record Approver answers for the Data Analyst scope and extend the plan for muscle
  citations and local navigation/screen events (planning iteration 2 follow-up; no feature ID yet).
- **What I did:** Recorded D-13–D-21, added PF-007/PF-008, P1.11, P2.12, D-22–D-24, draft
  [MUSCLE_EVIDENCE.md](../../MUSCLE_EVIDENCE.md), and updated plan/protocol/risk/spec language for
  local UI events, citations, confirmed metrics, baselines, and schema additions.
- **What I learned:** The Approver wants in-app analytics first, all metrics (including strength
  volume and nutrition quality), local navigation/screen events, and each muscle entity to carry
  anatomical + colloquial names, readable summaries, and educational/medical-journal citations.
- **Mistake made:** None.
- **Lesson:** When a confirmation changes an earlier prohibition (UI telemetry), remove every stale
  contradiction across plan/role/agent docs, not just the decision row.

### 2026-12-29 — Session 2

- **Task:** Add a Data Analyst role and connect local aggregations, trends, and improvement to
  explicit user actions (planning iteration 2; no feature ID yet).
- **What I did:** Added `docs/agents/analyst/MEMORY.md` and `SKILLS.md`, P-011–P-013, PF-005/PF-006
  proposals, P1.10 analytics contract, P2.10/P2.11 implementation tasks, tester reconciliation
  duties, and [ANALYTICS.md](../../ANALYTICS.md) draft v0.1. Recorded D-13–D-21 as open questions.
- **What I learned:** The handoff data model cannot support every promised analytics metric:
  strength volume lacks actual sets/reps/load fields, and nutrition lacks fiber/protein/water-content
  fields. Analytics contract must be reviewed before schema finalization.
- **Mistake made:** None.
- **Lesson:** Define metric/action contracts before the schema that must feed them; keep analytics
  read-only and require window, baseline, coverage, and action provenance on every output.

### 2026-12-29 — Session 1

- **Task:** Initialize the planning baseline from Planner Handoff v2.0 and the Approver-supplied
  profile PDF (P0.8).
- **What I did:** Inspected the workspace/environment, confirmed the Approver decisions, and wrote
  ENV/PLAN/RISK/SPEC/PROFILE_EXTRACT/EXECUTION_ORDER plus the full `docs/agents/` tree. Recorded
  corrections for Android toolchain requirements, FVM/VS Code settings, shell paths, and profile
  privacy.
- **What I learned:** Flutter 3.41.9's template defaults to compileSdk/targetSdk 36, AGP 8.11.1,
  Gradle 8.14, platform 36, build-tools 35.0.0, and JDK 17; the handoff's SDK 34 set would fail.
  FVM 4.4.1's `spawn` command can run Flutter before a project exists.
- **Mistake made:** Initially trusted `file`'s page count (8 pages) and a broad month-name regex
  that counted `X4 Jun` as a date; corrected with `pypdf` (54 pages) and a second date-header pass
  (84 dated sessions).
- **Lesson:** Treat extracted counts as untrusted until reconciled by a second method; record
  aggregate counts only and never copy raw health logs into tracked docs.

## Key Learnings (persistent, never rolled over)

- [L-001] KVM group changes and `.wslconfig` changes require a full WSL restart; HOST-1 must be run
  by the Approver from Windows because it terminates the active session.
- [L-002] The pinned Flutter 3.41.9 Android contract is platform 36, build-tools 35.0.0, JDK 17,
  compileSdk/targetSdk 36, AGP 8.11.1, Gradle 8.14; the API 34 AVD is still correct.
- [L-003] FVM 4's project marker is `.fvmrc`; the VS Code setting is `dart.flutterSdkPath` pointing
  at FVM's SDK symlink, not `flutter.sdkPath`.
- [L-004] The raw profile PDF stays in `private/profile/Workout.pdf` (gitignored, mode 600); only
  aggregated findings may enter tracked docs or tests.
- [L-005] P0.8 is complete, but the Phase 0 gate requires P0.7 and an Approver signature. Do not
  dispatch P1+ until both are recorded.
- [L-006] The existing GitHub remote is `lyndon-bot/chakra`; the product is still named Zen Monkey.
- [L-007] The analytics contract (P1.10) must be approved before the schema is finalized; every
  aggregate needs metric, window, baseline, coverage, and explicit-action provenance (P-011–P-013).
- [L-008] Analytics is read-only: it consumes approved domain formulas and must not award coins,
  unlock milestones, alter the avatar, or create a second scoring source.
- [L-009] The handoff schema did not include actual sets/reps/load or nutrition dimension fields;
  D-21 confirmed adding them. P1.10 specifies the fields and P1.4 implements them (B-003).
- [L-010] The Approver approved local navigation/screen events as additional analytics context
  (D-19), not as a replacement for explicit actions; D-24 must define minimal fields, opt-in/disable/purge,
  and retention before P1.10.
- [L-011] Every displayed muscle entity must be named anatomically and colloquially, summarized in
  readable form, and supported by verified educational/medical-journal citations; no fabricated
  links or medical advice (PF-007, P-015).
- [L-012] Exercise Scientist owns the canonical exercise/muscle/equipment taxonomy, wiki content,
  evidence/veracity, and hotlink vocabulary; Data Analyst, Design, and Coder consume it (PF-007).
- [L-013] Compound/isolation are exercise classes; supersets/circuits are workout structures;
  training load is not body weight and needs D-27 rules (PF-009).
- [L-014] Color coding is never the sole label; every equipment/class/body-area/format/evidence
  category also needs text/icon/shape (P-016, P1.13).
- [L-015] D-22–D-34 are confirmed: 897 exercises + 24 groups + all **63 source-derived regions**
  (61 muscle + 2 tendon; 50 count superseded), EN/ES, claim-level E1–E4, 1 journal + 1 institutional
  source per supported claim, equipment-family colors, straight/superset/circuit + sets/reps/load/
  RPE, curated term-ID/alias hotlinks + search, opt-in local UI events, and Exercise Scientist
  content ownership. D-34 retains debug/profile INTERNET tooling permission; release stays clean.
- [L-016] The pinned Flutter 3.41.9 Android license checker does not parse the new cmdline-tools
  24.0.0 Android CLI output; a local shim for `--licenses` using the bundled legacy class is
  required (B-004). The first Android debug build pulls NDK 28.2.13676358 + SDK CMake 3.22.1 and
  takes ~4.5 min cold. P0.5 remote extensions must be installed through the VS Code server IPC
  socket, not the Windows extension host.

## Entry template (required fields)

```markdown
### YYYY-MM-DD — Session N
- **Task**: <task ID + Feature/Bug ID>
- **What I did**: <brief, concrete>
- **What I learned**: <new observation>
- **Mistake made**: <required; write "None" if none>
- **Lesson**: <what to do differently; propose promotion if persistent>
```

## Rules

- Newest session first; maximum **50** session entries. Drop only the oldest session entry when the
  cap is reached. Never drop Key Learnings.
- `Mistake made` is mandatory, even if it is `None`.
- Propose persistent lessons for promotion to `SKILLS.md`; do not edit shared SKILLS directly.
- Read [PLAN.md](../../PLAN.md) and [EXECUTION_ORDER.md](../../EXECUTION_ORDER.md) before routing.
