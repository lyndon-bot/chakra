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

class _SchemaGroup {
  const _SchemaGroup({
    required this.label,
    required this.description,
    required this.tables,
  });

  final String label;
  final String description;
  final List<String> tables;
}

const _schemaGroups = <_SchemaGroup>[
  _SchemaGroup(
    label: 'PROFILE, SAFETY & DAILY LOGS',
    description:
        'Current targets, local dates, weight trend, meals with P1.10 quality dimensions, sleep nights, water, goals, and opt-in usage events.',
    tables: [
      'user_profiles',
      'weight_logs',
      'meal_logs',
      'sleep_logs',
      'water_logs',
      'goals',
      'usage_events',
    ],
  ),
  _SchemaGroup(
    label: 'WORKOUT PLANNING & LOGGING',
    description:
        'Plan blocks with P1.11 structures, target/actual sets and load modes, session-level logs, and completed-set records linked to canonical exercises.',
    tables: [
      'workout_plans',
      'workout_blocks',
      'workout_block_items',
      'workout_logs',
      'workout_set_logs',
    ],
  ),
  _SchemaGroup(
    label: 'ECONOMY, MILESTONES & AVATAR',
    description:
        'The append-only D-07 Zen Coin ledger, milestone triggers, localization-ready quote storage, and domain-owned avatar state.',
    tables: ['zen_transactions', 'milestones', 'quotes', 'monkey_state'],
  ),
  _SchemaGroup(
    label: 'EXERCISE TAXONOMY & EQUIPMENT',
    description:
        'The 63 canonical regions, 24 groups, body areas, equipment families/subtypes, and their mappings.',
    tables: [
      'muscle_groups',
      'muscle_regions',
      'muscle_group_memberships',
      'body_areas',
      'muscle_group_body_areas',
      'equipment_families',
      'equipment_subtypes',
    ],
  ),
  _SchemaGroup(
    label: 'EXERCISE REFERENCE & WIKI',
    description:
        'Exercise rows, source mappings, evidence claims, citations, terms/aliases, and key+locale reviewed text.',
    tables: [
      'exercise_entries',
      'exercise_muscle_contributions',
      'exercise_equipment_variants',
      'exercise_body_areas',
      'exercise_source_tokens',
      'wiki_claims',
      'wiki_citations',
      'wiki_claim_citations',
      'wiki_terms',
      'wiki_term_aliases',
      'localized_text',
    ],
  ),
];

class SchemaReviewPage extends StatelessWidget {
  const SchemaReviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('P1.4 local schema')),
      backgroundColor: ZenColors.paper,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
        children: [
          const Text('PHASE 1 · P1.4 ACCEPTED', style: _eyebrow),
          const SizedBox(height: 6),
          const Text(
            'A local structure for the whole practice',
            style: _display,
          ),
          const SizedBox(height: 8),
          const Text(
            'One local Drift database for logs, economy, exercise science, workout blocks, and opt-in usage context. Schema v2 applies the accepted P1.9 migrations on this review branch; no production data is migrated by this review build.',
            style: _body,
          ),
          const SizedBox(height: 14),
          const _SchemaSummary(),
          const SizedBox(height: 14),
          const _InfoCard(
            icon: Icons.info_outline_rounded,
            text:
                'Accepted 2026-12-30 and merged as cd47a5d; D-48 is confirmed. The schema consumes accepted P1.10/P1.11, final D-07 rules, D-21 fields, and confirmed D-06/D-08 decisions. The accepted P1.9 migration (v1 → v2) is applied on this review branch as a review candidate pending approval; it is not yet merged.',
          ),
          const SizedBox(height: 22),
          const _SectionTitle('Table inventory'),
          const SizedBox(height: 4),
          const Text(
            '34 tables. Grouped here for review; exact columns, checks, foreign keys, and indexes are in lib/data/app_database.dart and docs/SCHEMA.md.',
            style: _bodySmall,
          ),
          const SizedBox(height: 10),
          for (final group in _schemaGroups) ...[
            _SchemaGroupCard(group: group),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 12),
          const _SectionTitle('Guarantees in v1/v2'),
          const SizedBox(height: 10),
          const _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RuleRow(
                  icon: Icons.language_outlined,
                  title: 'Local day plus UTC timestamp',
                  text:
                      'User-action source rows capture their local date and event origin; D-24 usage events carry local date and screen context (no origin), and goals/ledger/avatar data are authoritative domain tables. Local review JSON files are not written into this database.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.account_tree_outlined,
                  title: 'Normalized blocks and sets',
                  text:
                      'Straight sets, supersets, and circuits use blocks/items; every completed set has a required canonical exercise FK, so ad-hoc and planned logs reach analytics the same way.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.receipt_long_outlined,
                  title: 'Append-only Zen ledger',
                  text:
                      'Two SQLite triggers, declared in ledger_triggers.drift and included in createAll, reject UPDATE/DELETE of zen_transactions. recursive_triggers=ON also blocks INSERT OR REPLACE; the balance is derived from the sum and guarded by the domain layer and balance_after check.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.hub_outlined,
                  title: 'Foreign keys on',
                  text:
                      'PRAGMA foreign_keys = ON is set in beforeOpen. The schema tests confirm foreign-key, enum, review-metadata, variant, and ledger-trigger rejection.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.fact_check_outlined,
                  title: 'Reviewable content',
                  text:
                      'Localized text, exercises, and wiki claims carry review states; reviewed/approved rows require a last-reviewed date, and citations require year and last-verified date. The 897-exercise dataset is not seeded here.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.no_food_outlined,
                  title: 'Privacy and display rules',
                  text:
                      'No calorie columns; no decimal body-weight display; body weight stays in weight_logs for trend/range bands only. Usage events are opt-in screen ID/time only; the schema enables purge, which P2 must implement.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.fact_check_outlined,
                  title: 'P1.9 recovery and goal migration',
                  text:
                      'Schema v2 adds sleep_logs.recovery_feeling (1–5 when present), constrains recovery_score to 0–100, and adds goals.metric_key, recurrence, status, and completed_at with the active/status mirror check. Migrated nights keep recovery_feeling null; invalid recovery caches clear to null; inactive v1 goals become archived.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _SectionTitle('Migration & tests'),
          const SizedBox(height: 10),
          const _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Schema v1 is the frozen initial schema (34 tables, 27 indexes, 2 ledger triggers). The current schema is v2: an explicit onUpgrade step migrates v1 → v2 by rebuilding only sleep_logs and goals. It adds sleep_logs.recovery_feeling (1–5 check), the recovery_score 0–100 check, and goals.metric_key, recurrence, status, and completed_at with the active/status mirror check. Existing rows are preserved; recovery_feeling is null on migrated nights, out-of-range recovery caches clear to null, and inactive v1 goals become archived. Unregistered transitions throw instead of opening a mismatched database. This follow-up migration is a review candidate pending approval; it is not yet merged.',
                  style: _body,
                ),
                SizedBox(height: 12),
                Text(
                  'Codegen: fvm dart run build_runner build\nSnapshots: test/drift_schemas/zen_monkey_v1.json (frozen v1) and test/drift_schemas/zen_monkey_v2.json (current v2)\nSchema tests: fvm flutter test test/app_database_test.dart (7 tests; 34 tables, 27 indexes, 2 triggers; v2 snapshot matches sqlite_master)\nMigration test: fvm flutter test test/database_migration_test.dart (v1 → v2 with Drift SchemaVerifier; data/defaults, recovery cache clearing, and ledger triggers).',
                  style: _bodySmall,
                ),
                SizedBox(height: 12),
                Text(
                  'Both snapshots are tracked at test/drift_schemas/zen_monkey_v1.json and test/drift_schemas/zen_monkey_v2.json. Generated code is not hand-edited.',
                  style: _bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _SectionTitle('Open contract boundaries'),
          const SizedBox(height: 10),
          const _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'D-06/D-08 avatar-stage, recovery-score, and goal-period rules are confirmed P1.9 decisions (see docs/SCORING.md); the schema stores domain outputs and does not compute them. The accepted P1.9 migrations (sleep_logs.recovery_feeling; goals metric_key/recurrence/status/completed_at) are applied at schema v2 on this review branch as a review candidate pending approval. P1.12 wiki content, claims, and citations are a review candidate (see the P1.12 wiki dataset page); the 137 source equipment gaps are resolved with provenance and the 28 other movement patterns / 37 medium-confidence calls remain flagged. The P1.8 quote library is accepted; the quotes table is not seeded here.',
                  style: _body,
                ),
                SizedBox(height: 10),
                Text(
                  'P1.4 acceptance enabled the P1.5 repository interfaces; P1.5, P1.7, and P1.9 decisions are accepted (cc4f519), and the P1.5 sleep/goal/analytics contracts are aligned to schema v2. P2 still owns production implementations.',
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

class _SchemaSummary extends StatelessWidget {
  const _SchemaSummary();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: ZenColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('SCHEMA SCOPE', style: _eyebrow),
          const SizedBox(height: 6),
          const Text(
            '34 tables · 27 indexes · 2 append-only triggers · schema v2',
            style: TextStyle(
              fontFamily: _serif,
              fontSize: 19,
              height: 1.25,
              fontWeight: FontWeight.w600,
              color: ZenColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'v1 + P1.9 migrations · migration 1 → 2 · snapshots v1/v2 · migration test',
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              fontWeight: FontWeight.w600,
              color: ZenColors.brandDeep,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Drift 2.31.0 · sqlite3 2.9.4 · sqlite3_flutter_libs 0.5.42. One local file: app-support/zen_monkey.sqlite. No network dependency.',
            style: _bodySmall,
          ),
        ],
      ),
    );
  }
}

class _SchemaGroupCard extends StatelessWidget {
  const _SchemaGroupCard({required this.group});

  final _SchemaGroup group;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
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
          const SizedBox(height: 9),
          ...group.tables.map(
            (table) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                table,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  color: ZenColors.brandDeep,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RuleRow extends StatelessWidget {
  const _RuleRow({required this.icon, required this.title, required this.text});

  final IconData icon;
  final String title;
  final String text;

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
              Text(text, style: _bodySmall),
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
      'P1.4 accepted · schema v2 (v1 → v2) · migration review candidate pending approval · no production data migrated',
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 10.5, color: ZenColors.muted),
    );
  }
}
