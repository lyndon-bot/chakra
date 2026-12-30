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

class _QuestionData {
  const _QuestionData({
    required this.number,
    required this.title,
    required this.detail,
  });

  final String number;
  final String title;
  final String detail;
}

const _questions = <_QuestionData>[
  _QuestionData(
    number: '1',
    title: 'Stage feel',
    detail:
        'Accept the 20/40/60/80 bands, ±2 hysteresis, initial band assignment, and one-step-per-day cadence? Alternatively prefer faster transitions or two-consecutive-day confirmation.',
  ),
  _QuestionData(
    number: '2',
    title: '90-min Posture default',
    detail:
        'Accept the 90-minutes-per-rolling-7-days cardio product default for Posture Lightness, or keep Posture unknown until a personal movement target exists (which would require a new profile field/migration)? Body weight stays excluded from Posture and every avatar input.',
  ),
  _QuestionData(
    number: '3',
    title: 'One active goal & aligned rollover',
    detail:
        'Confirm one active goal overall (vs one per type/metric), natural-period alignment that counts earlier qualifying logs in the current period, and periodic goals that auto-advance without per-period history.',
  ),
  _QuestionData(
    number: '4',
    title: 'All-three recovery inputs & 20–100 mapping',
    detail:
        'Confirm all three recovery inputs are required for a valid nightly score, the 1–5 → 20–100 mapping, and that both sleep target bounds are required (vs treating a single bound as a point target).',
  ),
  _QuestionData(
    number: '5',
    title: 'Weight IQR / ±1% band & no weight goal',
    detail:
        'Accept the personal 90-day IQR range band and ±1% median trend guard, and confirm that v1.0 has no weight goal, weight rate, or weight/avatar reward.',
  ),
];

class ScoringProposalPage extends StatelessWidget {
  const ScoringProposalPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('P1.9 scoring proposal')),
      backgroundColor: ZenColors.paper,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
        children: [
          const Text('PHASE 1 · P1.9 DECISION PROPOSAL', style: _eyebrow),
          const SizedBox(height: 6),
          const Text('Proposals for D-06 and D-08', style: _display),
          const SizedBox(height: 8),
          const Text(
            'Proposed avatar scoring, recovery normalization, goal periods, and weight-display rules for the Approver to accept or amend. This page is a decision proposal under review; it implements no formula and applies no migration.',
            style: _body,
          ),
          const SizedBox(height: 14),
          const _SummaryCard(),
          const SizedBox(height: 14),
          const _InfoCard(
            icon: Icons.info_outline_rounded,
            text:
                'D-06/D-08 open — proposal only, not approved; D-07 untouched. Every formula, threshold, default, and migration on this page is a recommendation awaiting Approver acceptance or amendment; no production code, schema, migration, asset, or test is changed.',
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
                      'Posture Lightness uses cardio minutes only; body weight is never an avatar input or reward. If approved, this proposal supersedes the SPEC §2 wording that lists weight trends as a Posture driver.',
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
          const _SectionTitle('Required schema migrations'),
          const SizedBox(height: 4),
          const Text(
            'Recommendations only — not applied. Schema v1 and lib/data/app_database.dart are unchanged; these migrations must be scheduled before P2.3/P2.8.',
            style: _bodySmall,
          ),
          const SizedBox(height: 10),
          const _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'RECOVERY · REQUIRED MIGRATION RECOMMENDATION',
                  style: _eyebrow,
                ),
                SizedBox(height: 8),
                _MigrationRow(
                  label: 'sleep_logs.recovery_feeling',
                  detail:
                      'INTEGER NULL CHECK (recovery_feeling IS NULL OR recovery_feeling BETWEEN 1 AND 5) — required for D-08 recovery; without it recovery/M-SLP-02 must show insufficient_data.',
                ),
                SizedBox(height: 14),
                Text(
                  'GOALS · REQUIRED MIGRATION RECOMMENDATION',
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
          const _SectionTitle('Five open questions for the Approver'),
          const SizedBox(height: 4),
          const Text(
            'These product choices remain open; the recommendations above are the proposed answers, not decisions.',
            style: _bodySmall,
          ),
          const SizedBox(height: 10),
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < _questions.length; i++) ...[
                  _QuestionRow(question: _questions[i]),
                  if (i < _questions.length - 1)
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
          Text('PROPOSAL SCOPE', style: _eyebrow),
          SizedBox(height: 6),
          Text(
            '24 decision rows · 37 test cases · 2 required schema-migration recommendations · 5 open Approver questions',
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
            'Covers D-06 avatar dimensions, Aura, Stability, stages and unknown handling; D-08 recovery, goals/rollover, and weight arrow/band. No new economy reward, weight goal, runtime import, or F-014 activation is proposed.',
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

class _QuestionRow extends StatelessWidget {
  const _QuestionRow({required this.question});

  final _QuestionData question;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 22,
          child: Text(
            question.number,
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
                question.title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: ZenColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(question.detail, style: _bodySmall),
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
      'P1.9 decision proposal · D-06/D-08 open · proposal only, not approved · D-07 untouched',
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 10.5, color: ZenColors.muted),
    );
  }
}
