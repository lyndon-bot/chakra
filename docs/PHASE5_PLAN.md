# Phase 5 — Post-Release Hardening (v1.0.x → v1.1 readiness)

**Started:** 2026-12-31 (America/Mexico_City), after the v1.0.0 stable release and the owner's
"proceed with the next phase" direction. The original v1.0 plan ended at Phase 4; this phase is a
new, explicitly gated post-release hardening phase. v1.0.1 was the owner-import crash hotfix;
v1.0.2 is the owner-approved imported-exercise mapping, muscle-group display, and remap follow-up. Public artifacts remain zero-`INTERNET` and
data-free; the owner's journal remains local under D-51.

## Objective

Close the known v1.0 gaps that do not require a new product specification, while keeping the
production app stable and evidence-driven, and prepare a v1.1.0 candidate for the Approver. A
v1.1.0 tag is **not** authorized by this plan; it requires a separate Approver decision after the
Phase 5 gate evidence.

## Workstreams

| ID | Workstream | Owner | Acceptance |
|---|---|---|---|
| **P5.0** | Owner-import crash hotfix (v1.0.1) | Coder | Reproduce/identify the owner-import crash path, replace the locked picker where needed, guard file type/size before reading, add tests, audit, publish v1.0.1 |
| **P5.1** | API 36 compatibility validation | Tester | Clean Pixel 8 API 36 AVD: install production APK, profile creation, owner import preview/confirm, core tab smoke, zero crash; record evidence and limitations. **Done for the 1.1.0+4 Phase 6 candidate on 2026-12-31:** clean Android 16 AVD, full owner import (103 sessions/2,545 sets/103 rewards), core tab smoke, no app crash; see [PHASE5_EVIDENCE.md](PHASE5_EVIDENCE.md) §3 |
| **P5.2** | Production wiki-table seeding/search | Coder | Approved asset data (174 muscle / 2,691 exercise / 120 term claims, citations, terms, aliases) seeded idempotently into schema v2 tables; tests/audit; no fabricated content; public APK remains data-free. **Done 2026-12-31** on the 1.1.0+5 candidate (carried into the current 1.1.0+7 candidate): 2,985 claims, 106 citations, 4,115 direct links, 120 terms, 748 table-storable aliases, 12,402 localized rows; startup count fast path, asset-backed search retained; see [PHASE5_EVIDENCE.md](PHASE5_EVIDENCE.md) §4 |
| **P5.3** | 63-region visual-ID mapping | Design/Coder | Exact 63-region mapping where approved artwork exists; unresolved regions explicitly marked; no invented anatomical visuals. **Proposed 2026-12-31:** 63 regions covered, 28 mapped to actual atlas IDs, 35 explicitly unresolved with reasons; `review_state=design_review_pending`, included in the +7 APK as data-only, not wired to runtime highlighting; see [PHASE5_EVIDENCE.md](PHASE5_EVIDENCE.md) §5 |
| **P5.4** | Credits, legal and Spanish localization follow-up | Design/Coder | Visible credits/attributions screen; EN/ES chrome audit; native-Spanish and legal review explicitly handed to the Approver (not self-approved). **Implemented 2026-12-31 in 1.1.0+7:** Profile → Sources & licenses shows required credits with an English/Español toggle, bundles seven source notices into the license page, and passes `credits_page_test.dart`; EN/ES audit records remaining English-only chrome. Legal/native-Spanish review remains open |
| **P5.5** | Owner-import follow-ups | Coder/Approver | **Owner-approved 2026-12-31:** show source muscle groups, match every imported exercise (with similarity fallback labelled), and allow in-app remapping. Implemented as schema v3 + `owner_import_entries`, session muscle-group cards, and Training -> Log -> Exercise mappings in **v1.0.2**; owner phone confirmation pending. Undated entries (239 for the owner) remain intentionally skipped; further follow-ups only as directed |
| **P5.6** | v1.1.0 readiness | Approver | Release candidate, tests/coverage, manifest/private-data audit, known-gates decision, explicit tag approval |

## Rules

- Do not cut a v1.1.0 tag without an explicit Approver decision.
- Patch releases for confirmed v1.0 defects/owner-approved follow-ups may be made under normal
  release workflow with evidence and the release audit; v1.0.1 (crash hotfix) and v1.0.2 (owner
  mapping/muscle-group/remap) are recorded in [PHASE5_EVIDENCE.md](PHASE5_EVIDENCE.md).
- Keep owner journal data out of Git and public release assets (D-51); preserve it locally.
- Preserve the v1.0 privacy boundary: zero `INTERNET` in production release APKs, no network
  dependency, no private-file bundling.
- Any new dependency must be audited (manifest, permissions, offline test) and locked.
- Legal review, native-Spanish review, and GitHub branch-protection administration remain human
  approvals; they are not claimed by agent verification.
