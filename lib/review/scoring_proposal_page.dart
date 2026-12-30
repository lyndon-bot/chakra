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

class _DecisionData {
  const _DecisionData({
    required this.number,
    required this.title,
    required this.detail,
  });

  final String number;
  final String title;
  final String detail;
}

const _decisions = <_DecisionData>[
  _DecisionData(
    number: '1',
    title: 'Stage feel confirmed: 20/40/60/80 with ±2 hysteresis',
    detail:
        'Confirmed: 20/40/60/80 stage bands, ±2 hysteresis (enter the next stage at 22/42/62/82; exit below 18/38/58/78), initial band assignment, and at most one stage step per local day. The recommended answer was accepted.',
  ),
  _DecisionData(
    number: '2',
    title: 'Posture Lightness: 90-minute default, weight excluded',
    detail:
        'Confirmed: the 90-minutes-per-rolling-7-days cardio product default applies to Posture Lightness; body weight stays excluded from Posture and every avatar input. The recommended answer was accepted.',
  ),
  _DecisionData(
    number: '3',
    title: 'One active goal with natural-period rollover',
    detail:
        'Confirmed: at most one active goal overall (not one per type/metric), natural-period alignment that counts earlier qualifying logs in the current period, and periodic goals that auto-advance without per-period history. The recommended answer was accepted.',
  ),
  _DecisionData(
    number: '4',
    title: 'All three recovery inputs required; 20–100 mapping',
    detail:
        'Confirmed: all three recovery inputs are required for a valid nightly score, the 1–5 → 20–100 mapping is used, and both sleep target bounds are required (a single bound is not treated as a point target). The recommended answer was accepted.',
  ),
  _DecisionData(
    number: '5',
    title: 'Weight display: 90-day IQR, ±1% guard, no weight goal',
    detail:
        'Confirmed: the personal 90-day Q1–Q3 range band and ±1% median trend guard apply, and v1.0 has no weight goal, weight rate, or weight/avatar reward. The recommended answer was accepted.',
  ),
];

class ScoringProposalPage extends StatelessWidget {
  const ScoringProposalPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('P1.9 accepted decisions')),
      backgroundColor: ZenColors.paper,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
        children: [
          const Text('PHASE 1 · P1.9 ACCEPTED DECISIONS', style: _eyebrow),
          const SizedBox(height: 6),
          const Text('D-06 and D-08 confirmed', style: _display),
          const SizedBox(height: 8),
          const Text(
            'Accepted avatar scoring, recovery normalization, goal periods, and weight-display rules for D-06 and D-08. D-06/D-08 were confirmed on 2026-12-30, D-07 is untouched, and the two accepted schema migrations are implemented at schema v2 on this review branch pending approval. This page records the accepted decisions; it implements no formula and does not itself apply a migration.',
            style: _body,
          ),
          const SizedBox(height: 14),
          const _SummaryCard(),
          const SizedBox(height: 14),
          const _InfoCard(
            icon: Icons.info_outline_rounded,
            text:
                'Accepted 2026-12-30 and merged as cc4f519 (release review-97a4d6d). D-06/D-08 are confirmed; D-07 is untouched. The two accepted schema migrations — sleep_logs.recovery_feeling and goals metric_key/recurrence/status/completed_at — are implemented at schema v2 on this review branch as a review candidate pending approval; they are not yet merged. Every formula, threshold, default, and migration on this page is the accepted record in docs/SCORING.md; the migration is implemented in lib/data/app_database.dart on this review branch.',
          ),
          const SizedBox(height: 22),
          const _SectionTitle('D-06 · avatar scoring'),
          const SizedBox(height: 10),
          const _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _FormulaBox(
                  lines: [
                    'Four dimensions (0–100): Muscle, Posture, Coat, Mental',
                    'Zen Aura = GM(Muscle, Posture, Coat, Mental)',
                    'Exercise = GM(Muscle, Posture)',
                    'Zen Stability = GM(Exercise, Coat, Mental, Hydration)',
                  ],
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.calculate_outlined,
                  title: 'Aura vs Stability',
                  detail:
                      'Aura is the geometric mean of the four visual dimensions. Stability is the geometric mean of the four health domains: exercise (itself GM of Muscle + Posture), Coat, Mental, and Hydration. Stability drives the five stages; it is not a sixth layer.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.calendar_month_outlined,
                  title: 'Stage bands 20/40/60/80 with ±2 hysteresis',
                  detail:
                      'Enter the next stage at 22/42/62/82 and exit below 18/38/58/78; initial confirmation uses the band table. Stage is evaluated at most once per local day, with at most one step up or down per day.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.help_outline_rounded,
                  title:
                      'Unknown is null; stage retained except deleted evidence',
                  detail:
                      'Unknown = null/unknown, never zero. Aura and Stability are unknown if any required input is unknown. The last confirmed stage is retained on ordinary gaps; deleted evidence clears it. Imported/starter rows never seed a score or stage, and source edits invalidate caches.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.monitor_weight_outlined,
                  title: 'Body weight excluded from Posture/avatar',
                  detail:
                      'Posture Lightness uses cardio minutes only; body weight is never an avatar input or reward. This accepted decision supersedes the SPEC §2 wording that lists weight trends as a Posture driver.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _SectionTitle('D-08 · recovery'),
          const SizedBox(height: 10),
          const _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _FormulaBox(
                  lines: [
                    'D = 100 × min(1, duration/target_min, target_max/duration)',
                    'Q=20×quality',
                    'F=20×feeling',
                    'R=0.4D+0.35Q+0.25F',
                  ],
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.schedule_outlined,
                  title: 'All three components required',
                  detail:
                      'Duration, quality, and recovery feeling must all be valid; missing any one or an invalid sleep target yields a null/unknown nightly score — no zero-fill or weight renormalization. Quality and feeling map 1→20 … 5→100.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.fact_check_outlined,
                  title: '1-decimal half-up',
                  detail:
                      'R is rounded half-up to 1 decimal and stored in sleep_logs.recovery_score; M-SLP-02 consumes it and never recomputes the 0.4/0.35/0.25 formula. Recovery feeling is 1–5.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _SectionTitle('D-08 · goals'),
          const SizedBox(height: 10),
          const _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RuleRow(
                  icon: Icons.calendar_today_outlined,
                  title: 'Day/week/month natural periods',
                  detail:
                      'Day, Monday–Sunday week, and calendar-month periods on captured local dates. A goal created mid-period uses the current natural period and counts earlier qualifying manual logs in that period; progress = clamp(current/target, 0, 1).',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.flag_outlined,
                  title: 'One active goal overall',
                  detail:
                      'At most one active goal overall in v1.0; lifecycle is active/completed/archived. A completed or archived goal frees the slot; M-GOAL-01 reads domain state and never rolls periods itself.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.loop_outlined,
                  title: 'Periodic auto-advance; once completes or archives',
                  detail:
                      'When today > period_end, periodic goals advance directly to the natural period containing today with current reset and no replay/history. Once goals complete when the target is met by period_end, otherwise archive; the user may archive at any time.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _SectionTitle('D-08 · weight display'),
          const SizedBox(height: 10),
          const _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RuleRow(
                  icon: Icons.trending_up_rounded,
                  title: '28-day median ±1% trend arrow',
                  detail:
                      'Use eligible manual readings in a 28-day window with at least 3 distinct dated readings, at least 1 in each 14-day half, and a ≥14-day span. Compare earlier and recent medians: down/up/steady at ±1%, a noise guard rather than a health threshold.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.timeline_outlined,
                  title: '90-day personal Q1–Q3 band',
                  detail:
                      'Use a 90-day personal window with at least 3 readings and a latest reading within 14 days. Compute Q1/Q3 by linear interpolation; labels Below/Within/Above your recent range with a paired non-judgmental clay/info color. Not a clinical or BMI band.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.monitor_weight_outlined,
                  title: 'No decimals, goal, or avatar reward',
                  detail:
                      'Never display decimal body weight, exact values, rate, or BMI. No weight goal, no weight rate, and no weight/avatar reward or D-07 coin/streak/milestone. P1.7’s 10 undated readings produce no arrow or band; its aggregate “down” direction is not rendered as ↓.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _SectionTitle('Accepted schema migrations'),
          const SizedBox(height: 4),
          const Text(
            'Accepted as part of P1.9 — now applied at schema v2 on this review branch, pending approval. Schema v1 remains the frozen baseline and the v1 → v2 migration adds the fields below; P2 still owns the production recovery and goal services. The migration is not yet merged.',
            style: _bodySmall,
          ),
          const SizedBox(height: 10),
          const _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'RECOVERY · ACCEPTED MIGRATION · APPLIED AT SCHEMA V2',
                  style: _eyebrow,
                ),
                SizedBox(height: 8),
                _MigrationRow(
                  label: 'sleep_logs.recovery_feeling',
                  detail:
                      'INTEGER NULL CHECK (recovery_feeling IS NULL OR recovery_feeling BETWEEN 1 AND 5) — applied at schema v2; schema v2 also adds the recovery_score 0–100 check and clears invalid legacy caches to null. M-SLP-02 still shows insufficient_data when required inputs are unknown.',
                ),
                SizedBox(height: 14),
                Text(
                  'GOALS · ACCEPTED MIGRATION · APPLIED AT SCHEMA V2',
                  style: _eyebrow,
                ),
                SizedBox(height: 8),
                _MigrationRow(
                  label: 'goals.metric_key',
                  detail: 'TEXT NULL — P1.10 metric ID or D-06 domain key.',
                ),
                SizedBox(height: 10),
                _MigrationRow(
                  label: 'goals.recurrence',
                  detail:
                      "TEXT NOT NULL DEFAULT 'once' CHECK (recurrence IN ('once','periodic')).",
                ),
                SizedBox(height: 10),
                _MigrationRow(
                  label: 'goals.status',
                  detail:
                      "TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active','completed','archived')); keep active as a mirror.",
                ),
                SizedBox(height: 10),
                _MigrationRow(
                  label: 'goals.completed_at',
                  detail: 'TEXT NULL — local completion date (YYYY-MM-DD).',
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _SectionTitle('Five resolved Approver questions'),
          const SizedBox(height: 4),
          const Text(
            'All five were resolved on 2026-12-30 when the Approver accepted the recommended answer (P1.9 merged as cc4f519). Each item below is a confirmed decision.',
            style: _bodySmall,
          ),
          const SizedBox(height: 10),
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < _decisions.length; i++) ...[
                  _DecisionRow(decision: _decisions[i]),
                  if (i < _decisions.length - 1)
                    const Divider(
                      height: 18,
                      thickness: 1,
                      color: ZenColors.line,
                    ),
                ],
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
          Text('ACCEPTED SCOPE', style: _eyebrow),
          SizedBox(height: 6),
          Text(
            '24 decision rows · 37 test cases · 2 accepted schema migrations implemented at schema v2 on this review branch (pending approval) · 5 resolved Approver questions',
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
            'Covers accepted D-06 avatar dimensions, Aura, Stability, stages and unknown handling; D-08 recovery, goals/rollover, and weight arrow/band. This decision record adds no new economy reward, weight goal, runtime import, or F-014 activation.',
            style: _bodySmall,
          ),
        ],
      ),
    );
  }
}

class _FormulaBox extends StatelessWidget {
  const _FormulaBox({required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ZenColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(
                line,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11.5,
                  height: 1.4,
                  color: ZenColors.brandDeep,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MigrationRow extends StatelessWidget {
  const _MigrationRow({required this.label, required this.detail});

  final String label;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: ZenColors.brandDeep,
          ),
        ),
        const SizedBox(height: 2),
        Text(detail, style: _bodySmall),
      ],
    );
  }
}

class _DecisionRow extends StatelessWidget {
  const _DecisionRow({required this.decision});

  final _DecisionData decision;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 22,
          child: Text(
            decision.number,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: ZenColors.brand,
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                decision.title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: ZenColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(decision.detail, style: _bodySmall),
            ],
          ),
        ),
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
      'P1.9 accepted decisions · D-06/D-08 confirmed 2026-12-30 · D-07 untouched · 2 accepted schema migrations applied at schema v2 on this review branch (pending approval)',
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 10.5, color: ZenColors.muted),
    );
  }
}
