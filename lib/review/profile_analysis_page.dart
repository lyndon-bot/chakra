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
const _miniLabel = TextStyle(
  fontSize: 10,
  fontWeight: FontWeight.w700,
  letterSpacing: 1.1,
  color: ZenColors.brandDeep,
);

class _SummaryMetric {
  const _SummaryMetric({required this.value, required this.label});

  final String value;
  final String label;
}

const _summaryMetrics = <_SummaryMetric>[
  _SummaryMetric(value: '85', label: 'dated sessions'),
  _SummaryMetric(value: '18', label: 'inferred early sessions'),
  _SummaryMetric(value: '19/24', label: 'muscle groups present'),
  _SummaryMetric(value: '28/85', label: 'sessions with cardio'),
  _SummaryMetric(value: '428/957', label: 'parsed sets-reps-load'),
  _SummaryMetric(value: '10', label: 'weight readings · direction only'),
];

class _MonthCount {
  const _MonthCount({required this.label, required this.count});

  final String label;
  final String count;
}

const _monthCounts = <_MonthCount>[
  _MonthCount(label: 'June · partial (Jun 23–30)', count: '2'),
  _MonthCount(label: 'July · full month', count: '13'),
  _MonthCount(label: 'August · full month', count: '15'),
  _MonthCount(label: 'September · full month', count: '12'),
  _MonthCount(label: 'October · full month', count: '12'),
  _MonthCount(label: 'November · full month', count: '12'),
  _MonthCount(label: 'December · partial (Dec 1–28)', count: '19'),
];

class _GroupCount {
  const _GroupCount({required this.name, required this.count});

  final String name;
  final String count;
}

const _topGroups = <_GroupCount>[
  _GroupCount(name: 'core', count: '79/85'),
  _GroupCount(name: 'forearms', count: '77/85'),
  _GroupCount(name: 'trapezius', count: '76/85'),
];

const _absentGroups = <_GroupCount>[
  _GroupCount(name: 'ribs', count: '0/85'),
  _GroupCount(name: 'rotator-cuff', count: '0/85'),
  _GroupCount(name: 'serratus', count: '0/85'),
  _GroupCount(name: 'shins', count: '0/85'),
  _GroupCount(name: 'tendons', count: '0/85'),
];

class ProfileAnalysisPage extends StatelessWidget {
  const ProfileAnalysisPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('P1.7 baseline report')),
      backgroundColor: ZenColors.paper,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
        children: [
          const Text('PHASE 1 · P1.7 ACCEPTED', style: _eyebrow),
          const SizedBox(height: 6),
          const Text('A baseline with its limits attached', style: _display),
          const SizedBox(height: 8),
          const Text(
            'An aggregate-only baseline from the approved public starter profile: dated session counts, 24-group presence, cardio text tokens, parsed-load estimates, and body-weight direction only. Early dates and the year are labelled inferences, not recorded history.',
            style: _body,
          ),
          const SizedBox(height: 14),
          const _SummaryCard(),
          const SizedBox(height: 14),
          const _InfoCard(
            icon: Icons.info_outline_rounded,
            text:
                'Accepted 2026-12-30 and merged as cc4f519. This is aggregate-only planning evidence from the public starter asset — not a new PDF extraction, runtime seed, or medical assessment. The report produces no ANALYTICS insight and no runtime import.',
          ),
          const SizedBox(height: 22),
          const _SectionTitle('Privacy & method'),
          const SizedBox(height: 10),
          const _InfoCard(
            icon: Icons.lock_outline_rounded,
            text:
                'Aggregate public starter only: no raw entries, no exact or decimal body weight, no runtime seed. F-014 remains inactive (D-09); this is not an ANALYTICS report or insight. Missing dimensions stay unknown, never zero: food/color, sleep, water, RPE, strength duration, structured cardio duration, rest days, and calories are not recorded. The raw PDF and private profile files were not accessed.',
          ),
          const SizedBox(height: 22),
          const _SectionTitle('Monthly dated sessions'),
          const SizedBox(height: 4),
          const Text(
            'Month buckets use the starter’s date string with the inferred year. June and December are partial coverage; the per-month counts are not comparable rates.',
            style: _bodySmall,
          ),
          const SizedBox(height: 10),
          const _MonthlyCard(),
          const SizedBox(height: 22),
          const _SectionTitle('Reconciliation & inference'),
          const SizedBox(height: 10),
          const _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RuleRow(
                  icon: Icons.fact_check_outlined,
                  title: '85 dated sessions vs preliminary 84',
                  detail:
                      'The public starter has 85 date-stamped sessions on 85 distinct dates. The earlier pass missed one heading with a del variant and a month typo; the +1 is a starter reconciliation, not a new PDF extraction. The preliminary 84 remains provenance only.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.calendar_month_outlined,
                  title: '2026 is inferred, not recorded',
                  detail:
                      'Weekday alignment under D-42: 78 of 80 weekday-labelled headings align with 2026; two Monday labels in August conflict. Month and week buckets inherit this inferred year and must be re-bucketed if the year is not confirmed.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.date_range_outlined,
                  title: 'Inferred early section · low confidence',
                  detail:
                      '239 undated lines regroup into 18 inferred sessions dated May 12–Jun 20, 2026 on a Tue/Thu/Sat, three-session/week assumption (9 May, 9 June). Confidence is low; the original 239 lines remain provenance only and are not extra history. These 18 are not added to the 85.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _SectionTitle('24-group presence'),
          const SizedBox(height: 10),
          const _PresenceCard(),
          const SizedBox(height: 22),
          const _SectionTitle('Cardio composition'),
          const SizedBox(height: 10),
          const _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RuleRow(
                  icon: Icons.directions_run_outlined,
                  title: '28 of 85 dated sessions include cardio',
                  detail:
                      '19 short 10-minute · 8 longer explicit · 1 unknown (no explicit minute token). 57 dated sessions have no cardio line. Among cardio sessions the shares are 67.9% / 28.6% / 3.6%.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.timer_off_outlined,
                  title: 'Text tokens, not structured duration',
                  detail:
                      'A session counts as cardio from kind == cardio or a cardio tag; short/longer classification uses explicit minute tokens in the public raw text. There is no structured duration field, so no total cardio minutes, calories, heart rate, intensity, or distance is calculated.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.notes_outlined,
                  title: 'Longer tokens & early cardio',
                  detail:
                      'The eight longer tokens are 15 min (5), 40 min (1), and 45 min (2) — counts of text tokens, not measured bouts. Inferred early cardio (13 of 18 sessions: 11 ten-minute, 2 unknown) stays separate and low-confidence.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _SectionTitle('Parsed-load caveat'),
          const SizedBox(height: 10),
          const _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '428 of 957 group-mapped lines (360 dated, 68 early) have non-null sets, reps, and load parsed from the starter fields: 750 sets, 666 reps, and 672 load fields in total.',
                  style: _body,
                ),
                SizedBox(height: 10),
                Text(
                  'These are parser estimates, not production M-WRK-04 training volume. Missing fields, mixed kg/lb units, superset headers, combined machines, and typos make them approximate; only 37 of 957 lines (3.9%) carry a canonical exercise ID.',
                  style: _bodySmall,
                ),
                SizedBox(height: 10),
                Text(
                  'No training-volume, RPE, or calorie claim is derived from these estimates.',
                  style: _bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _SectionTitle('Body-weight direction only'),
          const SizedBox(height: 10),
          const _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '10 weight readings · direction down. All readings are in the undated early section; their dates, measurement conditions, and time ordering are unknown.',
                  style: _body,
                ),
                SizedBox(height: 10),
                Text(
                  'No exact or decimal body-weight values, no rate of change, no goal, and no medical or causal conclusion is reported. Body weight stays trend/range-only; D-08 band and arrow rules were confirmed after this report (see docs/SCORING.md), and the starter unit inconsistency remains an open normalization issue.',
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('REPORT SCOPE', style: _eyebrow),
          const SizedBox(height: 6),
          const Text(
            'Aggregate-only public starter baseline',
            style: TextStyle(
              fontFamily: _serif,
              fontSize: 18,
              height: 1.25,
              fontWeight: FontWeight.w600,
              color: ZenColors.ink,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            '85 dated sessions · 18 inferred early sessions · 19/24 groups · 28/85 sessions with cardio · 428/957 parsed sets-reps-load · 10 weight readings, direction only',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              fontWeight: FontWeight.w600,
              color: ZenColors.brandDeep,
            ),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 10.0;
              final columns = constraints.maxWidth >= 300 ? 2 : 1;
              final width =
                  (constraints.maxWidth - spacing * (columns - 1)) / columns;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final metric in _summaryMetrics)
                    SizedBox(
                      width: width,
                      child: _MetricTile(metric: metric),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          const Text(
            'All figures are recomputed from the public starter asset. The 18 inferred early sessions are held apart from the 85 dated sessions.',
            style: _bodySmall,
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.metric});

  final _SummaryMetric metric;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ZenColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            metric.value,
            style: const TextStyle(
              fontFamily: _serif,
              fontSize: 26,
              height: 1,
              fontWeight: FontWeight.w600,
              color: ZenColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            metric.label,
            style: const TextStyle(
              fontSize: 11,
              height: 1.3,
              color: ZenColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthlyCard extends StatelessWidget {
  const _MonthlyCard();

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
          const Row(
            children: [
              Expanded(child: Text('MONTH · 2026 INFERRED', style: _miniLabel)),
              SizedBox(width: 12),
              Text('DATED', style: _miniLabel),
            ],
          ),
          const SizedBox(height: 6),
          for (final month in _monthCounts)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      month.label,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: ZenColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    month.count,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: ZenColors.ink,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          const Divider(height: 16, thickness: 1, color: ZenColors.line),
          const Row(
            children: [
              Expanded(
                child: Text(
                  'Total dated · Jun 23–Dec 28',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: ZenColors.ink,
                  ),
                ),
              ),
              SizedBox(width: 12),
              Text(
                '85',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: ZenColors.ink,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'The inferred early window is separate: 9 sessions in May and 9 in June, May 12–Jun 20, low confidence. No individual session dates are listed.',
            style: _bodySmall,
          ),
        ],
      ),
    );
  }
}

class _PresenceCard extends StatelessWidget {
  const _PresenceCard();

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
          const Text(
            'Session-level presence from mapped exercise lines. Presence only — not weakness, volume, activation, muscle size, recovery, or a medical assessment.',
            style: _bodySmall,
          ),
          const SizedBox(height: 12),
          const Text('TOP OBSERVED (SESSION PRESENCE)', style: _miniLabel),
          const SizedBox(height: 6),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              for (final group in _topGroups)
                _GroupChip(name: group.name, count: group.count),
            ],
          ),
          const SizedBox(height: 12),
          const Text('ABSENT FROM DATED SESSIONS', style: _miniLabel),
          const SizedBox(height: 6),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              for (final group in _absentGroups)
                _GroupChip(name: group.name, count: group.count, absent: true),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            '19 of 24 canonical groups appear. The inferred early section covers 18 groups and adds none of the five absent groups; it is not merged into these counts. Target/supporting roles are collapsed, so presence cannot show meaningful volume or balance.',
            style: _bodySmall,
          ),
        ],
      ),
    );
  }
}

class _GroupChip extends StatelessWidget {
  const _GroupChip({
    required this.name,
    required this.count,
    this.absent = false,
  });

  final String name;
  final String count;
  final bool absent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: ZenColors.line),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            name,
            style: TextStyle(
              fontSize: 11,
              fontWeight: absent ? FontWeight.w600 : FontWeight.w500,
              color: absent ? ZenColors.warning : ZenColors.ink,
            ),
          ),
          Text(
            count,
            style: const TextStyle(
              fontSize: 9.5,
              color: ZenColors.muted,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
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
      'P1.7 accepted · aggregate-only public starter · no runtime seed · F-014 inactive',
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 10.5, color: ZenColors.muted),
    );
  }
}
