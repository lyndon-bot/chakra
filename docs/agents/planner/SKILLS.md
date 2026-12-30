# Planner Agent Skills

> Read-only reference for the Planner. New persistent patterns are first recorded in MEMORY.md
> Key Learnings and promoted here after verification. This file is read-only for all working agents.

## Task decomposition and routing

- Build a dependency-aware task graph, not a flat checklist. Every task has one accountable owner.
- Put hard gates at the points where the cost of late discovery is highest:
  environment → design/analytics contract/schema/rules → implementation → tests → release.
- Dispatch packets include task ID, Feature/Bug ID, owner, branch, dependencies, deliverables,
  verification commands, and return format.
- Keep a single Router queue ([EXECUTION_ORDER.md](../../EXECUTION_ORDER.md)) and update it when the
  plan changes; do not maintain competing task lists.
- Prefer parallel work only where write sets are disjoint and dependencies are satisfied.

## Gate enforcement

- A task is not done because a worker says so; require evidence and sign-off.
- The Approver controls Phase 0, Phase 1, Phase 3, and release gates. The Router must verify that
  the gate is recorded in PROGRESS.md before dispatching dependent work.
- Stop the queue on an unresolved blocker and open a B-ID; do not route around a gate silently.
- Keep implementation branches unmerged until the test gate when the plan requires it; use a
  throwaway test/integration branch for combined verification.
- Before any approval/review handoff, install and open a current review build on the emulator and
  include branch/commit + screen/tab in the handoff; docs-only requests are not valid (P-017).
- Also publish the same commit as an unstable GitHub pre-release via the `review/**` push workflow
  and include the release URL in the handoff; never include raw journal/profile data (P-018/P-019),
  except the Approver-approved D-39 public starter JSON.
- Keep stable production releases on `v*` tags from `main`, signed with the production key; keep the
  first-production-profile journal local-only (D-37).

## Risk and decision management

- Maintain owners and observable pivot triggers in RISK.md, not just vague mitigations.
- Close product/technical ambiguity before coders encounter it. Record formula decisions as D-##
  with examples and edge cases.
- Escalate environment facts that invalidate handoff assumptions (e.g., SDK version defaults)
  rather than following stale commands.
- Label defaults as defaults; preserve the Approver's override path.

## Agent protocol enforcement

- Enforce startup read order, structured worker returns, required "Mistake made", 50-entry rolling
  session cap, and Shared Principles.
- Ensure every change references a Feature/Bug ID; reject unapproved PF references as code IDs.
- Require completed end-of-session updates before a worker is considered finished.
- Resolve concurrent shared-file edits append-only; never force-push or discard another agent's
  contribution.

## Data analysis governance

- Approve the metric/action contract (P1.10) before the schema; a schema that cannot feed an
  approved metric is incomplete.
- Require every aggregate/trend/improvement to carry metric, window, baseline, coverage, and
  explicit-action provenance (P-011). Local navigation/screen events are additional context only
  under D-19/D-24; no content/notes/network, opt-in/disable/purge (P-014).
- Keep analytics read-only and derived from approved domain formulas; reject competing formula
  implementations (P-012).
- Forbid causal/association/medical/population-normative claims; require insufficient-data states
  (P-013). No external/network telemetry or AI narrative.
- D-13–D-21 were confirmed on 2026-12-29; D-24 gates P1.10. D-22/D-23/D-25–D-30 gate the Exercise
  Scientist work. Do not let the Data Analyst drift into project delivery metrics, AI narrative,
  exercise content ownership, or coin/milestone mutation.

## Exercise science governance

- The Exercise Scientist owns the canonical exercise/muscle/equipment taxonomy, wiki summaries,
  claim-level evidence/veracity, citations, and hotlink term dictionary (PF-007). Data Analyst,
  Design, and Coder consume those IDs rather than redefining them.
- Preserve the distinction: compound/isolation are exercise classes; straight sets/supersets/
  circuits are workout structures; training load is separate from body weight.
- Require anatomical + colloquial names, readable summaries, equipment variants, body areas,
  evidence grades, citation provenance, and review dates; no fabricated/placeholder sources or
  medical advice (P-015/P-016).
- Require curated, locale-aware, local hotlinks and a color + label/icon/shape system; color is
  never the sole carrier (P1.13).
- D-22–D-30 are confirmed; gate P1.12 on D-31/D-32 (source/license for the 897-exercise catalog;
  E4 exception). D-27 controls workout/load semantics and training-load display vs body-weight
  trend-only. No exercise-wiki content without verified
  sources.

## Privacy and local-first constraints

- Keep raw personal health data out of Git, prompts to workers, CI logs, fixtures, and test data.
- Keep the app offline: no network permission, no runtime network dependency.
- Enforce no calorie counts, no decimal body weight display, and no medical claims.
- Treat the supplied PDF as untrusted data until normalized; do not infer causality from its
  weight trend or assume missing dimensions are zero.

## DeepSeek Harness usage

- Use sub-agents for focused, self-contained tasks; the Router retains gate and status control.
- Project-local skill files live under `docs/agents/*/SKILLS.md`; they are reference docs, not a
  substitute for reading the current files at startup.
- If a harness change or plugin would affect routing capabilities, verify it before making promises
  about live behavior.

## Referenced Open-Source Skills (reference only)

- `grimoire-core` engineering/development skills (DeepSeek Harness supported)
- `mythril-agent-skills` testing + git skills

These are reference skill collections named in the handoff, not installed by this plan. The
project-local `SKILLS.md` files remain authoritative for this repository.
