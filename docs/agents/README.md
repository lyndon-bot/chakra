# Agent Memory & Feedback Protocol

**Authority:** Implements §4 of the Planner Handoff v2.0, with the Approver decisions of
2026-12-29. If a worker's instructions conflict with this file, stop and ask the Router.  
**First read:** [PRINCIPLES.md](PRINCIPLES.md), [FEATURES.md](FEATURES.md), [BUGS.md](BUGS.md),
[PROGRESS.md](PROGRESS.md), then your own role's `MEMORY.md` and `SKILLS.md`.

---

## 1. Files and ownership

```text
docs/agents/
├── README.md              # This protocol
├── PRINCIPLES.md          # Shared principles; core immutable; learned append-only
├── PROGRESS.md            # Journey log and gates; single source of project status
├── BUGS.md                # Numbered defects
├── FEATURES.md            # Numbered features + proposed features awaiting approval
├── planner/
│   ├── MEMORY.md
│   └── SKILLS.md
├── design/
│   ├── MEMORY.md
│   └── SKILLS.md
├── analyst/
│   ├── MEMORY.md
│   └── SKILLS.md
├── exercise-scientist/
│   ├── MEMORY.md
│   └── SKILLS.md
├── infra/
│   ├── MEMORY.md
│   └── SKILLS.md
├── coder/
│   ├── MEMORY.md
│   └── SKILLS.md
└── tester/
    ├── MEMORY.md
    └── SKILLS.md
```

- `PRINCIPLES.md`, `FEATURES.md`, `BUGS.md`, and `PROGRESS.md` are **shared**.
- Each role owns its `MEMORY.md` and may append only its own observations/lessons.
- `SKILLS.md` files are **read-only for agents**. The Planner/Router promotes confirmed learnings
  after verification. The Approver prunes learned principles and approves any core change.
- Raw personal data is never an input to committed docs or fixtures; see §8.

## 2. Startup protocol — read before work

Every worker reads, in this order:

1. `docs/agents/PRINCIPLES.md`
2. `docs/agents/FEATURES.md`
3. `docs/agents/BUGS.md`
4. `docs/agents/PROGRESS.md`
5. `docs/agents/<role>/MEMORY.md`
6. `docs/agents/<role>/SKILLS.md`
7. The current task packet, its referenced `F-###`/`B-###`, and any linked decision `D-##` in
   [PLAN.md](../PLAN.md)
8. For analytics-related tasks, [ANALYTICS.md](../ANALYTICS.md) and the approved P1.10 contract.
   The Data Analyst reads it at startup; Coder/Design read it when rendering insight cards.
9. For exercise/muscle wiki tasks, PF-007–PF-009, the P1.11/P1.12 dataset, and
   [EXERCISE_WIKI.md](../EXERCISE_WIKI.md), [MUSCLE_TAXONOMY.md](../MUSCLE_TAXONOMY.md), plus [MUSCLE_EVIDENCE.md](../MUSCLE_EVIDENCE.md).
10. For color-coded exercise taxonomy/UI tasks, the P1.13 Design system and the approved
    equipment/class/grade label contract.
11. For review handoffs and GitHub release artifacts, [RELEASES.md](../RELEASES.md) plus the
    `review-release` workflow.

The Router reads the shared files and PROGRESS before every dispatch. The Data Analyst
(`docs/agents/analyst/`) and Exercise Scientist (`docs/agents/exercise-scientist/`) are the two
additional roles. D-22–D-39, D-05, and D-09 were resolved on 2026-12-29; F-011–F-019 are approved and
F-014/import is inactive.

## 3. Task interpretation

The Router sends a task ID and a domain-level instruction. The worker translates it into concrete
work grounded in the task's Feature/Bug ID and acceptance criteria. Example:

- Router: “Implement the avatar visual change.”
- Coder interpretation: “F-001: read derived `monkey_state` via a Drift stream, map the
  muscle-profile JSON to the Design-approved SVG layer IDs, and apply `flutter_svg` tinting.”
- If an unapproved rule is needed (threshold, weight, date boundary), stop and ask; do not invent it.

## 4. Required worker return

Every return must contain:

```text
Feature: F-### (or Bug: B-###)
Status: pending | in_progress | review | done
What I did:
Files changed:
Tests run:
Mistake/Blocker: [reference B-### if any]
Lesson:
```

Rules:

- Prefer `Feature: F-###`; for bug fixes use `Bug: B-###`. If both apply, list both.
- **Status `done` requires Tester or Approver sign-off.** The worker sets `review` and provides evidence.
- `Tests run` must show the command and result, not just “tests pass”.
- `Mistake/Blocker` is mandatory. Write `None` if there was genuinely no mistake/blocker.
- A blocker becomes a `B-###` entry immediately.
- A new feature idea does not become code. Return it to the Planner; the Approver must approve and
  number it before implementation.

### 4.1 Approval review handoff gate

The Approver requires a viewable version before every approval/review request (P-017):

- Install the current review build on the running emulator and leave it open on the screen/tab that
  represents the work under review.
- Publish the same commit as an **unstable GitHub pre-release** using the `review/**` branch push
  workflow; include the release URL in the handoff (P-018/P-019). Stable production releases are
  separate `v*` tags on `main` signed with the production key (D-37).
- The handoff must state the branch, commit, build/entrypoint, release URL, and the screen/tab to
  inspect.
- A docs-only review still needs an in-app review screen and a release; do not hand off docs alone.
- Do not request review while an older build is open or when the app cannot be launched. If no build
  or release can be produced, stop and report the blocker instead of asking for approval.

## 5. End-of-session updates

At the end of a session, in this order:

1. **Own MEMORY.md** — prepend a Session Log entry (newest first), with the required fields. Cap at
   **50 entries**: drop the oldest session entry only; never drop Key Learnings.
2. **PRINCIPLES.md** — if a new principle is genuinely needed, append it under Learned Principles
   with a new unique `P-###`. Do not edit or delete existing entries.
3. **BUGS.md** — append any new defect immediately if not already recorded; statuses are
   `open` → `in_progress` → `done` (done requires Tester/Approver verification).
4. **FEATURES.md** — update status only if the task is complete; move to `review` until sign-off.
5. **PROGRESS.md** — append the journey entry with the task/feature ID, agent, date, and icon.
6. **SKILLS.md** — never edit directly; propose promotion in the return or in your MEMORY.

`PROGRESS.md` is the single source of truth for status. If tables conflict, PROGRESS and the
authoritative gate record win; correct the other file with a note.

## 6. Status model and numbering

- Feature status: `pending` → `in_progress` → `review` → `done`.
- Bug status: `open` → `in_progress` → `done`.
- `done` requires Tester or Approver verification. Self-reported completion is not sign-off.
- Feature IDs `F-###` are allocated only after Approver approval. The proposals in FEATURES.md
  (`PF-###`) are not valid code references.
- Bug IDs `B-###` are allocated by appending; never reuse or renumber.
- Principle IDs `P-###` are unique and immutable; learned entries may be pruned only by the Approver.
- Decisions use `D-##` in [PLAN.md](../PLAN.md) §6.

## 7. Gates

The current gates are:

- **Phase 0 checkpoint:** after P0.7 + P0.8. No feature work before sign-off; signed off
  2026-12-29.
- **Phase 1 checkpoint:** design/schema/quotes/rules, the analytics contract, local UI-event policy,
  exercise wiki/taxonomy/evidence dataset, exercise visual system, and feature approvals. Signed
  off 2026-12-30 (P1.9 schema v2 and P1.12 dataset accepted); Phase 2 is authorized. P1.6 remote
  protection, P1.8 legal/credit/Spanish, and P2.12 runtime/seeding remain outstanding gates.
- **Phase 3 checkpoint:** test report, analytics reconciliation, citation/veracity completeness,
  wiki/hotlink, exercise color/label, workout-block, local UI-event privacy checks, and defect
  status before any Phase 2 PR merges to `develop`.
- **Release:** P4.2 + P4.3 before P4.4.

P0.8 is done. Do not assume that the next gate is open because an artifact exists.

## 8. Privacy and safety

- The Approver's raw workout PDF is at `private/profile/Workout.pdf` (gitignored, mode 600). Do not
  copy it into tracked files, tests, fixtures, PRs, CI logs, or issues.
- Use synthetic data for tests. Aggregate counts/ranges may appear only as approved in
  [PROFILE_EXTRACT.md](../PROFILE_EXTRACT.md).
- The app is local-only. Never add `INTERNET` to the manifest or introduce a network runtime path.
- The app gives no medical advice and makes no diagnosis. Notes about pain/discomfort stay user
  observations; do not convert them into advice or scores.
- Never add calorie counts, calorie-burn numbers, or decimal weight displays.
- Exercise/muscle wiki content must include anatomical + colloquial names, readable summaries,
  equipment/body-area taxonomy, claim-level evidence grades, and verified educational/medical-journal
  citations. No fabricated/unverifiable links, medical advice, or diagnosis (P-015–P-016).
- Exercise categories must be color-coded **and** labeled with text/icons; color is never the sole
  carrier of equipment, exercise class, block format, body area, or evidence grade. Hotlinks are
  curated and local (P-016).
- Analytics is read-only and local. Primary inputs are explicit health logs, goals, and economy
  actions. Local navigation/screen events are allowed only under the D-19/D-24 policy: **off by
  default and opt-in**, minimal event fields (screen ID/time only), no notes/inputs/content, no
  network, no third-party SDK, purge on disable.
  Every aggregate/insight must carry metric, window, coverage, and action references, and must not
  imply cause or medical advice (P-011–P-014).
- Never run host-destructive commands (notably `wsl --shutdown`) from inside WSL. HOST-1 is an
  Approver action.

## 9. Concurrency and shared-file discipline

- Workers may work in parallel in separate branches. Shared files are appended, not rewritten.
- Before editing a shared file, re-read it. Do not reorder or delete another agent's entries.
- If two updates touch the same rows, the Router serializes the merge or resolves by re-applying
  both additive changes. Never force-push or discard another agent's record.
- A task's `MEMORY.md` entry goes on the worker's branch and is merged with the task.
- The Router is responsible for ensuring the gate-dependent tasks do not run early.

## 10. Session-log cap and required fields

**Cap: 50 entries per agent.** The handoff template's example cap of 20 was superseded by the
Approver's 2026-12-29 decision. Newest first. Key Learnings are persistent and never rolled over.

Every Session Log entry must include:

```markdown
### YYYY-MM-DD — Session N
- **Task**: <task ID + Feature/Bug ID>
- **What I did**: <brief, concrete>
- **What I learned**: <new observation>
- **Mistake made**: <required; write "None" if none>
- **Lesson**: <what to do differently; propose promotion if persistent>
```

## 11. Handoff sequence to a worker

1. Router dispatches: task ID, owner, branch, `F-###`/`B-###`, deliverables, acceptance criteria,
   gates, and the return format.
2. Worker reads the startup files.
3. Worker works on its branch, runs checks, and returns §4.
4. Worker performs the end-of-session updates in §5.
5. Router updates shared gate state only when sign-off criteria are met; Approver signs checkpoints.

The current numbered queue is in [EXECUTION_ORDER.md](../EXECUTION_ORDER.md).
