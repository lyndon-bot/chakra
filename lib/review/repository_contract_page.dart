import 'package:flutter/material.dart';

import '../theme/zen_tokens.dart';

const _serif = 'serif';
const _eyebrow = TextStyle(
  fontSize: 10.5,
  fontWeight: FontWeight.w700,
  letterSpacing: 1.6,
  color: ZenColors.brand,
);
const _display = TextStyle(
  fontSize: 29,
  height: 1.08,
  fontWeight: FontWeight.w600,
  letterSpacing: -0.4,
  color: ZenColors.ink,
);
const _body = TextStyle(fontSize: 14.5, height: 1.45, color: ZenColors.ink);
const _bodySmall = TextStyle(fontSize: 12, height: 1.4, color: ZenColors.muted);

class _RepositoryEntry {
  const _RepositoryEntry({
    required this.name,
    required this.file,
    required this.boundary,
  });

  final String name;
  final String file;
  final String boundary;
}

class _RepositoryGroup {
  const _RepositoryGroup({
    required this.label,
    required this.description,
    required this.entries,
  });

  final String label;
  final String description;
  final List<_RepositoryEntry> entries;
}

const _repositoryGroups = <_RepositoryGroup>[
  _RepositoryGroup(
    label: 'PROFILE & DAILY LOGS',
    description:
        'Current profile targets, trend-only weight, meals, sleep, hydration, and goal state. Local dates and explicit origin travel with every event draft.',
    entries: [
      _RepositoryEntry(
        name: 'ProfileRepository',
        file: 'profile_repository.dart',
        boundary:
            'One local profile; current targets only; sleep-target ordering and positive cup volume; the usage consent flag is read-only here and preserved on save.',
      ),
      _RepositoryEntry(
        name: 'WeightTrendRepository',
        file: 'weight_trend_repository.dart',
        boundary:
            'Trend direction plus an opaque D-08 band token only — no decimal weight read/display API; reading input is write-only; origins labelled; D-08 policy delegated.',
      ),
      _RepositoryEntry(
        name: 'MealRepository',
        file: 'meal_repository.dart',
        boundary:
            'Exactly five distinct color tokens; quality and processing are nullable, with unknown staying null; no calories, grams, or macros; diversity/processing scores are domain outputs.',
      ),
      _RepositoryEntry(
        name: 'SleepRepository',
        file: 'sleep_repository.dart',
        boundary:
            'Night buckets by local wake date; end after start; quality and recovery feeling 1–5; schema v2 recoveryFeeling/recoveryScore fields align with sleep_logs; the recovery score is an approved D-08 output and is never computed here.',
      ),
      _RepositoryEntry(
        name: 'HydrationRepository',
        file: 'hydration_repository.dart',
        boundary:
            'Positive cups; the daily total is a source aggregate; target-hit comparison comes from the profile and approved domain, not a repository formula.',
      ),
      _RepositoryEntry(
        name: 'GoalRepository',
        file: 'goal_repository.dart',
        boundary:
            'Goal types, period dates, metric key, recurrence, status, and completed date; schema v2 fields carry through with active mirrored from status, one active goal enforced at the repository boundary, and rollover/completion still D-08 domain decisions — the repository never auto-rolls.',
      ),
    ],
  ),
  _RepositoryGroup(
    label: 'WORKOUT',
    description:
        'Atomic plan saves and completed-set logging against canonical exercise references. Targets are never reconstructed as actuals.',
    entries: [
      _RepositoryEntry(
        name: 'WorkoutPlanRepository',
        file: 'workout_plan_repository.dart',
        boundary:
            'Atomic save of plan, blocks, and items; straight-set versus superset/circuit validation; canonical exercise/equipment refs; deleting a plan keeps sessions with a null plan ID.',
      ),
      _RepositoryEntry(
        name: 'WorkoutSessionRepository',
        file: 'workout_session_repository.dart',
        boundary:
            'Completed/actual sets require canonical exercise IDs (including ad-hoc), reps or duration, valid load/RPE combinations, captured local date, and origin; no rewards or calories.',
      ),
    ],
  ),
  _RepositoryGroup(
    label: 'TAXONOMY & WIKI',
    description:
        'Canonical P1.11 IDs, 24-group/63-region reference reads, claim-level evidence, and displayable localized content.',
    entries: [
      _RepositoryEntry(
        name: 'ExerciseLibraryRepository',
        file: 'exercise_library_repository.dart',
        boundary:
            'Reviewed/approved content only; localized names and summaries with fallback; local search/filter by class, category, body area, and equipment; canonical taxonomy IDs; no evidence-grade filter.',
      ),
      _RepositoryEntry(
        name: 'ExerciseTaxonomyRepository',
        file: 'exercise_taxonomy_repository.dart',
        boundary:
            '24 groups / 63 regions / 7 equipment families; region contributions 0.3/0.6/1.0; group rollup is max, never sum; full_body remains derived.',
      ),
      _RepositoryEntry(
        name: 'ExerciseWikiRepository',
        file: 'exercise_wiki_repository.dart',
        boundary:
            'Claim-level E1–E4 only, never an exercise-wide grade; citations stay in source language; reviewed/approved only; only hotlink_enabled aliases; local search and no network/tracking.',
      ),
      _RepositoryEntry(
        name: 'LocalizationRepository',
        file: 'localization_repository.dart',
        boundary:
            'Requested locale → EN fallback with usedFallback; only displayable review states; missing text is never fabricated.',
      ),
    ],
  ),
  _RepositoryGroup(
    label: 'ECONOMY & PROGRESSION',
    description:
        'The append-only ledger, approved milestone triggers, quote unlocks, and storage for domain-owned avatar outputs.',
    entries: [
      _RepositoryEntry(
        name: 'EconomyRepository',
        file: 'economy_repository.dart',
        boundary:
            'Append-only, no update/delete; unique sourceEventId idempotency; no-negative-balance guard; balance is the sum (never balanceAfter); scoreboard/streak is D-07 domain output; imported history excluded.',
      ),
      _RepositoryEntry(
        name: 'MilestoneRepository',
        file: 'milestone_repository.dart',
        boundary:
            'Stable key idempotency; only approved in-app triggers call record; no auto-trigger or award from imported history; mark-seen state only.',
      ),
      _RepositoryEntry(
        name: 'QuoteRepository',
        file: 'quote_repository.dart',
        boundary:
            'EN/ES text and commentary with fallback marker; unlock state only; unlock spending is coordinated with EconomyRepository; P1.8 provenance fields need P2 mapping/migration.',
      ),
      _RepositoryEntry(
        name: 'AvatarStateRepository',
        file: 'avatar_state_repository.dart',
        boundary:
            'Stores and serves D-06/D-08 domain outputs only; nullable stage, scores, and dimensions mean unknown, never zero; no formula or threshold lives here.',
      ),
    ],
  ),
  _RepositoryGroup(
    label: 'CONTEXT & PRIVACY',
    description:
        'Opt-in usage context with a single consent owner, a screen allowlist, and a finite retention window.',
    entries: [
      _RepositoryEntry(
        name: 'UsageEventRepository',
        file: 'usage_event_repository.dart',
        boundary:
            'Off by default; explicit opt-in; minimal screen ID/time/local date only; allowlisted; disableAndPurge is atomic; 30-local-day retention; single writer of consent; context only, never evidence.',
      ),
    ],
  ),
  _RepositoryGroup(
    label: 'ANALYTICS SOURCE',
    description:
        'Read-only source rows and provenance for P2.10, with invalidation instead of metric logic.',
    entries: [
      _RepositoryEntry(
        name: 'AnalyticsSourceRepository',
        file: 'analytics_source_repository.dart',
        boundary:
            'Stable IDs, local dates, and origin; schema v2 sleep rows expose recovery feeling/score and goal rows expose metric key/recurrence/status/completedAt for domain consumption; notes and body weight omitted; no metric, coverage, or window formulas; usage context gated by opt-in; deleted refs reported missing; invalidation stream for caches.',
      ),
    ],
  ),
];

class RepositoryContractPage extends StatelessWidget {
  const RepositoryContractPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('P1.5 repository interfaces')),
      backgroundColor: ZenColors.paper,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
        children: [
          const Text('PHASE 1 · P1.5 ACCEPTED', style: _eyebrow),
          const SizedBox(height: 6),
          const Text('Interfaces before implementation', style: _display),
          const SizedBox(height: 8),
          const Text(
            'P1.5 defines the plain-Dart boundaries between features and local storage: one repository per aggregate root, reactive reads and explicit writes, shared local-day and origin rules, and no domain formulas in data access. Accepted 2026-12-30 and merged as cc4f519; still interface-only, with no production SQL or Drift repository implemented yet. The Sleep, Goal, and AnalyticsSource contracts include the accepted P1.9 fields at schema v2 on this review branch (pending approval).',
            style: _body,
          ),
          const SizedBox(height: 14),
          const _SummaryCard(),
          const SizedBox(height: 14),
          const _InfoCard(
            icon: Icons.info_outline_rounded,
            text:
                'Accepted 2026-12-30 and merged as cc4f519. No production Drift or SQL implementations yet — interface-only; P2 implements these interfaces. P1.5 adds no seed or profile data. The sleep/goal/analytics contracts align with the P1.9 schema v2 fields on this review branch; the schema v2 migration is a review candidate pending approval.',
          ),
          const SizedBox(height: 22),
          const _SectionTitle('Repository map'),
          const SizedBox(height: 4),
          const Text(
            'Six aggregate domains, 18 interfaces. One repository per aggregate root; interfaces never expose QueryExecutor, Drift tables, raw SQL, or widget concerns.',
            style: _bodySmall,
          ),
          const SizedBox(height: 10),
          for (final group in _repositoryGroups) ...[
            _RepositoryGroupCard(group: group),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 12),
          const _SectionTitle('Shared contract rules'),
          const SizedBox(height: 10),
          const _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RuleRow(
                  icon: Icons.calendar_today_outlined,
                  title: 'LocalDate + LocalDayService',
                  detail:
                      'LocalDate is a strict civil YYYY-MM-DD value; events carry a UTC instant and a captured local date. LocalDayService is the only source of “now” and the only UTC→local-date conversion. Repositories never call DateTime.now() or do naive local-time arithmetic; retention and scoreboards take an explicit today/through date.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.privacy_tip_outlined,
                  title: 'Consent ownership',
                  detail:
                      'UsageEventRepository is the single writer of user_profiles.usage_events_opt_in. ProfileRepository exposes the flag read-only and preserves it on save; enable and disable+purge are atomic. P2 must call purgeExpired at open, foreground, and periodic hooks for the 30-local-day window.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.history_toggle_off_rounded,
                  title: 'Imported history excluded',
                  detail:
                      'RecordOrigin.manual/imported travels on action rows. Only explicit in-app actions may append ledger entries or record milestones — there is no import path. Imported history is excluded from rewards, streaks, and milestones, and analytics provenance labels it.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.monitor_weight_outlined,
                  title: 'No decimal weight API',
                  detail:
                      'WeightTrendRepository returns trend direction and an opaque D-08 band token. WeightReadingInput is write-only; no repository read or UI contract returns or formats body weight as a decimal. Training load is exact kg/lb and separate from body weight.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.calculate_outlined,
                  title: 'No formulas in repositories',
                  detail:
                      'D-06/D-08 avatar, recovery, goal, and weight-display outputs come from the approved domain (P1.9); D-07 reward amounts, weekly keys, streaks, and scoreboard come from the approved economy domain; analytics windows, coverage, and metric formulas belong to P1.10/P2.10. Nullable fields mean unknown, never zero.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.receipt_long_outlined,
                  title: 'Append-only ledger',
                  detail:
                      'EconomyRepository has no update or delete path; unique sourceEventId enforces idempotency; a no-negative-balance guard applies; balance is derived from the sum, never a stored balanceAfter; imported history cannot create rewards.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.analytics_outlined,
                  title: 'Analytics read-only + invalidation',
                  detail:
                      'AnalyticsSourceRepository reads source rows with stable IDs, local dates, and origin; notes and body weight are omitted; usage context is gated by opt-in; deleted refs are reported missing. It only emits invalidations for caches — P2.10 owns metrics, coverage, windows, and insights.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _SectionTitle('Scope boundary'),
          const SizedBox(height: 10),
          const _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No production Drift or SQL implementations yet. P2 implements these contracts with AppDatabase, an injected LocalDayService, the usage-event screen allowlist, and approved domain policies; SQL stays out of widgets.',
                  style: _body,
                ),
                SizedBox(height: 10),
                Text(
                  'No schema changes from P1.5 itself. Schema v1 remains the frozen baseline; this review branch applies the accepted P1.9 migration at schema v2 (34 tables, 27 indexes, 2 ledger triggers). P1.5 adds no seed or profile data; Sleep, Goal, and AnalyticsSource contracts cover the v2 fields, and P2 still owns production implementations.',
                  style: _bodySmall,
                ),
                SizedBox(height: 10),
                Text(
                  'P1.9 D-06/D-08 rules are confirmed (see docs/SCORING.md); the two accepted P1.9 schema migrations are applied at schema v2 on this review branch as a review candidate pending approval, and nullable or opaque fields must not be filled with invented rules. P1.12 dataset ingestion and quote seeding remain separate work.',
                  style: _bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Center(child: _BuildLine()),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: ZenColors.line),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('CONTRACT SCOPE', style: _eyebrow),
          SizedBox(height: 6),
          Text(
            '18 repository interfaces · 23 Dart libraries · interface-only contract',
            style: TextStyle(
              fontFamily: _serif,
              fontSize: 18,
              height: 1.25,
              fontWeight: FontWeight.w600,
              color: ZenColors.ink,
            ),
          ),
          SizedBox(height: 10),
          Text(
            'Imports use lib/data/repositories/repositories.dart. A no-op compile fake verifies that every interface can be implemented together; it creates no production or raw profile data. P1.5 changes no UI, seed, or asset; the P1.9 schema v2 migration is separate follow-up work on this review branch.',
            style: _bodySmall,
          ),
        ],
      ),
    );
  }
}

class _RepositoryGroupCard extends StatelessWidget {
  const _RepositoryGroupCard({required this.group});

  final _RepositoryGroup group;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ZenColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(group.label, style: _eyebrow),
          const SizedBox(height: 4),
          Text(group.description, style: _bodySmall),
          const SizedBox(height: 8),
          for (var i = 0; i < group.entries.length; i++) ...[
            _RepositoryRow(entry: group.entries[i]),
            if (i < group.entries.length - 1)
              const Divider(height: 16, thickness: 1, color: ZenColors.line),
          ],
        ],
      ),
    );
  }
}

class _RepositoryRow extends StatelessWidget {
  const _RepositoryRow({required this.entry});

  final _RepositoryEntry entry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              entry.name,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: ZenColors.ink,
              ),
            ),
            Text(
              entry.file,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 10.5,
                color: ZenColors.brandDeep,
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(entry.boundary, style: _bodySmall),
      ],
    );
  }
}

class _RuleRow extends StatelessWidget {
  const _RuleRow({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: ZenColors.brand),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: ZenColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(detail, style: _bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ZenColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: ZenColors.brand),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: ZenColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ZenColors.line),
      ),
      child: child,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: _eyebrow.copyWith(color: ZenColors.ink, letterSpacing: 1.3),
    );
  }
}

class _BuildLine extends StatelessWidget {
  const _BuildLine();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'P1.5 accepted (cc4f519) · 18 interfaces · 23 Dart libraries · interface-only · P1.9 fields aligned at schema v2 (review candidate) · no production Drift/SQL implementations',
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 10.5, color: ZenColors.muted),
    );
  }
}
