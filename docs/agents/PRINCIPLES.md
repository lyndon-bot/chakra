# Shared Principles

> All agents read this before work. Append new learned principles at the end.
> Format: `[P-###] Principle statement — contributed by <agent> — <date>`
> Core Principles are immutable and set by the Approver. Learned Principles are append-only;
> only the Approver may prune or reword a learned entry.

## Core Principles (immutable, set by Approver)

- [P-001] Never add the `INTERNET` permission to the Android manifest.
- [P-002] All data is stored locally; there is no runtime network dependency.
- [P-003] No calorie numbers are displayed; use food color tiers and non-calorie nutrition dimensions.
- [P-004] Every change must reference a Feature ID or Bug ID.

## Learned Principles (append-only)

- [P-005] Changing WSL2 KVM group membership requires a full WSL restart before it takes effect in the running session. — infra — 2026-12-29
- [P-006] Drift in-memory tests must use `NativeDatabase.memory()`. — tester — 2026-12-29
- [P-007] Raw personal health data stays local and gitignored; only approved aggregate findings may enter tracked docs, tests, PRs, or CI. — planner (Approver decision) — 2026-12-29
- [P-008] The project repository is the existing `lyndon-bot/chakra`; the product name remains Zen Monkey. — planner (Approver decision) — 2026-12-29
- [P-009] Flutter 3.41.9's Android toolchain contract is compileSdk/targetSdk 36, minSdk 24, platform 36, build-tools 35.0.0, AGP 8.11.1, Gradle 8.14, KGP 2.2.20, and JDK 17; do not silently mix versions. — infra (pre-flight) — 2026-12-29
- [P-010] A host WSL restart (`wsl --shutdown`) is an Approver action from Windows; agents must not run it from inside the working WSL session. — planner/infra (pre-flight) — 2026-12-29
- [P-011] Every user-facing aggregate, trend, or improvement must be reproducible from explicit local user actions and must carry its metric, window, baseline, coverage, and contributing action references; missing data is not zero. — data-analysis role addition — 2026-12-29
- [P-012] Analytics is read-only and derived: it consumes approved domain records and formulas and must not mutate logs, economy, or avatar state or duplicate a competing scoring formula. — data-analysis role addition — 2026-12-29
- [P-013] Insights describe observations, not causes or medical advice: no causal claims, prescriptions, population norms, or diagnoses; show coverage and label insufficient data. — data-analysis role addition — 2026-12-29
- [P-014] Local navigation/screen events may be collected only as local-only, minimal usage data (screen ID/time only; no notes/inputs/content, no network, no third-party SDK), off by default and opt-in, with purge-on-disable control; they never replace evidence from explicit user actions. — planner (Approver D-19; D-24 confirmed 2026-12-29) — 2026-12-29
- [P-015] Every displayed muscle entity must pair its anatomical name with common/colloquial name(s), a readable educational summary, and verified educational/medical-journal citations with provenance and review dates; no fabricated links or medical advice. — planner (Approver requirement) — 2026-12-29
- [P-016] The local exercise wiki/taxonomy must be concise, localized, citation-backed, and readable offline; exercise categories must be color-coded **and** labeled with text/icons, and hotlinks must be curated and local. No fabricated evidence or universal “best exercise” claims. — planner (Approver requirement) — 2026-12-29

- [P-017] Before any approval/review handoff, install and leave open a current review build on the running emulator; state the branch/commit, build, and screen/tab to inspect. Do not ask for review from an old build or from docs alone; if no build can be produced, stop and escalate. — planner (Approver rule) — 2026-12-29
- [P-018] Every review revision must also be published as a downloadable GitHub Release from the same commit, including the review APK, the production-release APK for offline audit, and SHA-256 checksums; never include raw journal/profile data. Both the live emulator build (P-017) and the release URL are required for handoff. — planner (Approver rule) — 2026-12-29
- [P-019] Review releases are unstable GitHub pre-releases; stable production releases are version-tagged `main` releases. Use separate stable review and production signing keys stored only in GitHub Actions secrets; the supplied journal is the local-only source for the first production profile and never enters public release assets. — planner (Approver rule) — 2026-12-29
- [P-020] Profile-mapping JSON import in the review gate uses the system file picker, validates locally, and stores only on-device; it never uploads data or embeds it in public releases. Production history import remains separately gated. — planner (Approver rule) — 2026-12-29
- [P-021] The mapped starter profile JSON is approved as public bundled data (D-39); the raw PDF, imported files, and private account/profile data remain local-only. The review app may fall back to the bundled starter only when no local profile exists. — planner (Approver rule) — 2026-12-29
- [P-022] Exercise-detail estimates must stay labelled: best-guess early dates are inferred (not recorded), "growth" means training-load progress from parsed sets/reps/load (not muscle size), and map percentages are relative reference contribution levels (100/60/30), not measured activation. Never present estimates as measured facts. — planner (Approver decisions D-40–D-43) — 2026-12-29
- [P-023] Exercise technique illustrations must come from an approved licensed source. The free-exercise-db image files are not shipped while their copyright is unresolved; RepDB free-tier illustrations require "Exercise data by RepDB (repdb.co)" credit. Base-movement illustrations must be labelled as such, and every exercise must keep a step-flow guide; source gaps are explicitly review-authored or called out. — planner (Approver D-44) — 2026-12-29

## Operating notes

- A Feature/Bug ID reference is mandatory in worker returns, PRs, and commit messages where
  applicable. Do not fabricate an ID; ask the Planner.
- If a learned principle conflicts with a fresh verified finding, stop and ask the Router to
  resolve it. Do not silently edit another agent's entry.
- Confirmed patterns may be promoted to the relevant `SKILLS.md` by the Planner after verification.
  `SKILLS.md` files are read-only for working agents.
- Do not add a new Core Principle; that requires the Approver.
