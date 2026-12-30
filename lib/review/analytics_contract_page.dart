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

class _MetricSpec {
  const _MetricSpec({
    required this.id,
    required this.name,
    required this.unit,
    required this.grain,
    required this.coverage,
    required this.sign,
  });

  final String id;
  final String name;
  final String unit;
  final String grain;
  final String coverage;
  final String sign;
}

class _MetricGroup {
  const _MetricGroup({required this.label, required this.metrics});

  final String label;
  final List<_MetricSpec> metrics;
}

const _metricGroups = <_MetricGroup>[
  _MetricGroup(
    label: 'WORKOUT',
    metrics: [
      _MetricSpec(
        id: 'M-WRK-01',
        name: 'Strength sessions',
        unit: 'sessions',
        grain: 'rolling-7 / week',
        coverage: 'records',
        sign: 'up',
      ),
      _MetricSpec(
        id: 'M-WRK-02',
        name: 'Cardio minutes',
        unit: 'minutes',
        grain: 'rolling-7 / week',
        coverage: 'records',
        sign: 'up',
      ),
      _MetricSpec(
        id: 'M-WRK-03',
        name: 'Muscle-group coverage',
        unit: 'groups of 24',
        grain: 'rolling-7 / week',
        coverage: 'records',
        sign: 'up',
      ),
      _MetricSpec(
        id: 'M-WRK-04',
        name: 'Strength training volume',
        unit: 'kg',
        grain: 'week / month',
        coverage: 'records',
        sign: 'up',
      ),
    ],
  ),
  _MetricGroup(
    label: 'SLEEP',
    metrics: [
      _MetricSpec(
        id: 'M-SLP-01',
        name: 'Nights inside target range',
        unit: 'nights',
        grain: 'rolling-7 / week',
        coverage: 'calendar',
        sign: 'up',
      ),
      _MetricSpec(
        id: 'M-SLP-02',
        name: 'Average recovery score',
        unit: 'domain points',
        grain: 'rolling-7 / week',
        coverage: 'calendar',
        sign: 'up',
      ),
    ],
  ),
  _MetricGroup(
    label: 'NUTRITION',
    metrics: [
      _MetricSpec(
        id: 'M-NUT-01',
        name: 'Meal color diversity',
        unit: 'colors / meal',
        grain: 'rolling-7 / week',
        coverage: 'calendar',
        sign: 'up',
      ),
      _MetricSpec(
        id: 'M-NUT-02',
        name: 'Meals with 3+ colors',
        unit: 'meals',
        grain: 'rolling-7 / week',
        coverage: 'calendar',
        sign: 'up',
      ),
      _MetricSpec(
        id: 'M-NUT-03',
        name: 'Processing mix',
        unit: 'ratio ultra-processed',
        grain: 'rolling-7 / week',
        coverage: 'calendar',
        sign: 'down',
      ),
      _MetricSpec(
        id: 'M-NUT-04a',
        name: 'Fiber richness',
        unit: 'ordinal average',
        grain: 'rolling-7 / week',
        coverage: 'calendar',
        sign: 'up',
      ),
      _MetricSpec(
        id: 'M-NUT-04b',
        name: 'Protein-source quality',
        unit: 'ordinal average',
        grain: 'rolling-7 / week',
        coverage: 'calendar',
        sign: 'up',
      ),
      _MetricSpec(
        id: 'M-NUT-04c',
        name: 'Water content',
        unit: 'ordinal average',
        grain: 'rolling-7 / week',
        coverage: 'calendar',
        sign: 'up',
      ),
    ],
  ),
  _MetricGroup(
    label: 'HYDRATION',
    metrics: [
      _MetricSpec(
        id: 'M-HYD-01',
        name: 'Target-hit days',
        unit: 'days',
        grain: 'rolling-7 / week',
        coverage: 'calendar',
        sign: 'up',
      ),
    ],
  ),
  _MetricGroup(
    label: 'ECONOMY · STREAK · GOALS',
    metrics: [
      _MetricSpec(
        id: 'M-ECO-01',
        name: 'Zen Coin balance',
        unit: 'coins',
        grain: 'week / month',
        coverage: 'authoritative',
        sign: 'neutral',
      ),
      _MetricSpec(
        id: 'M-ECO-02',
        name: 'Workout streak',
        unit: 'days',
        grain: 'week',
        coverage: 'authoritative',
        sign: 'up',
      ),
      _MetricSpec(
        id: 'M-GOAL-01',
        name: 'Goal progress',
        unit: 'ratio 0–1',
        grain: 'active goal period',
        coverage: 'authoritative',
        sign: 'toward target',
      ),
    ],
  ),
  _MetricGroup(
    label: 'AVATAR · META',
    metrics: [
      _MetricSpec(
        id: 'M-AV-01',
        name: 'Zen Stability & avatar state',
        unit: 'domain state',
        grain: 'week',
        coverage: 'authoritative',
        sign: 'domain',
      ),
      _MetricSpec(
        id: 'M-COV-01',
        name: 'Coverage by domain',
        unit: 'ratio 0–1',
        grain: 'rolling-7 / week',
        coverage: 'meta',
        sign: 'neutral',
      ),
    ],
  ),
];

class AnalyticsContractPage extends StatelessWidget {
  const AnalyticsContractPage({super.key});

  @override
  Widget build(BuildContext context) {
    const metricCount = 18;
    return Scaffold(
      appBar: AppBar(title: const Text('P1.10 analytics contract')),
      backgroundColor: ZenColors.paper,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
        children: [
          const Text('PHASE 1 · P1.10 ACCEPTED', style: _eyebrow),
          const SizedBox(height: 6),
          const Text('Analytics with a ledger of reasons', style: _display),
          const SizedBox(height: 8),
          const Text(
            'Local, deterministic metrics with explicit windows, baselines, coverage gates, and an inspectable insight object. This is a synthetic contract preview; the analytics engine is not part of this build.',
            style: _body,
          ),
          const SizedBox(height: 14),
          const _SummaryCard(metricCount: metricCount),
          const SizedBox(height: 18),
          const _InfoCard(
            icon: Icons.info_outline_rounded,
            text:
                'Accepted 2026-12-30 and merged as ed980e7. D-13–D-21, D-24, and D-47 are confirmed; this page remains a synthetic contract preview. M-SLP-02 and M-AV-01 consume domain outputs from D-06/D-08 and are not recomputed by analytics.',
          ),
          const SizedBox(height: 22),
          const _SectionTitle('Metric dictionary'),
          const SizedBox(height: 4),
          const Text(
            '15 confirmed metric families, 18 metric IDs. Coverage mode and improvement sign are part of the contract, not UI decoration.',
            style: _bodySmall,
          ),
          const SizedBox(height: 10),
          for (final group in _metricGroups) ...[
            _MetricGroupCard(group: group),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 12),
          const _SectionTitle('Windows, baselines & coverage'),
          const SizedBox(height: 10),
          const _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RuleRow(
                  icon: Icons.calendar_today_outlined,
                  title: 'Windows',
                  detail:
                      'Local day, rolling-7, Monday–Sunday week, and calendar month. Current partial weeks/months compare with the same-length prefix of the prior period and are labelled partial.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.compare_arrows_rounded,
                  title: 'Baseline',
                  detail:
                      'Previous equal-length window; add the user’s current personal target when one exists. No population, other-user, or clinical comparisons.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.fact_check_outlined,
                  title: 'Coverage gate',
                  detail:
                      'Calendar: ratio ≥ 0.5 and observed ≥ ceil(0.5 × expected). Records: ratio ≥ 0.8 with the metric minimum. Authoritative: ledger/domain state readable. Meta: report only.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.help_center_outlined,
                  title: 'States',
                  detail:
                      'ready · insufficient_data · no_baseline · empty. Missing data is never zero; below gate never produces a trend.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.language_outlined,
                  title: 'Units',
                  detail:
                      'Counts and whole units; averages to one decimal; training volume to the nearest whole kg. No calorie conversion, no decimal body-weight display.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _SectionTitle('Insight object sample'),
          const SizedBox(height: 4),
          const Text(
            'Synthetic sample. The engine returns values, coverage, provenance, and a copy key; the UI localizes the text.',
            style: _bodySmall,
          ),
          const SizedBox(height: 10),
          const _InsightSampleCard(),
          const SizedBox(height: 10),
          const _CodeCard(),
          const SizedBox(height: 22),
          const _SectionTitle('Local usage context · D-24'),
          const SizedBox(height: 10),
          const _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RuleRow(
                  icon: Icons.toggle_off_outlined,
                  title: 'Off by default',
                  detail:
                      'The user explicitly opts in; disabling purges all usage events immediately. No network or third-party SDK.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.schedule_outlined,
                  title: 'Minimal & short-lived',
                  detail:
                      'Screen ID, event time/local date, and a local row ID only. No notes, inputs, or content. Events older than 30 local days are purged.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.link_outlined,
                  title: 'Context, never evidence',
                  detail:
                      'Usage events appear only as separately labelled context refs. They never produce a health metric, cause, diagnosis, target, or proof of a health outcome.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _SectionTitle('Schema delta for P1.4'),
          const SizedBox(height: 10),
          const _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RuleRow(
                  icon: Icons.fitness_center_outlined,
                  title: 'Workout sessions & sets',
                  detail:
                      'Session log with kind, local date, duration, effort tag, RPE, origin, and timestamps. Completed sets resolve to a canonical exercise; load modes follow P1.11. Volume excludes assisted/bodyweight/band/none loads.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.restaurant_outlined,
                  title: 'Nutrition quality',
                  detail:
                      'Per-meal fiber richness, protein-source quality, and water content as low/medium/high enums (protein low/mixed/high); unknown stays null.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.location_on_outlined,
                  title: 'Local date & origin',
                  detail:
                      'Every analytics source row captures its local date and origin (manual/imported). Imported history never creates streaks, coins, or milestones.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.receipt_long_outlined,
                  title: 'Usage events & ledger',
                  detail:
                      'usage_events has only the D-24 minimal fields. M-ECO-01/02 consume the D-07 append-only Zen Coin ledger and approved scoreboard state.',
                ),
                SizedBox(height: 12),
                _RuleRow(
                  icon: Icons.cached_outlined,
                  title: 'Invalidation',
                  detail:
                      'Source edits/deletes, target changes, and usage-event disable/purge invalidate derived insights. No insight may reference a deleted or unauthorized row.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _SectionTitle('Decision boundary'),
          const SizedBox(height: 10),
          const _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'P1.10 is accepted: metric decomposition and signs, window/coverage gates, the insight object shape, the 30-day usage-event retention, and the P1.4 schema delta are now normative.',
                  style: _body,
                ),
                SizedBox(height: 10),
                Text(
                  'D-06 (avatar/Zen Stability thresholds) and D-08 (recovery normalization and goal rollover) are confirmed P1.9 decisions (see docs/SCORING.md). Analytics consumes those domain outputs; it does not invent them. P1.5 repository interfaces and the P1.7 aggregate-only profile report are accepted; the two accepted P1.9 schema migrations are applied at schema v2 on this review branch as a review candidate pending approval. P1.12 wiki content and citations are a review candidate pending approval (see the P1.12 wiki dataset page).',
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
  const _SummaryCard({required this.metricCount});

  final int metricCount;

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
          const Text('CONTRACT SCOPE', style: _eyebrow),
          const SizedBox(height: 6),
          Text(
            '$metricCount metric IDs · 4 window grains · 4 coverage modes · 30-day local usage retention',
            style: const TextStyle(
              fontFamily: _serif,
              fontSize: 18,
              height: 1.25,
              fontWeight: FontWeight.w600,
              color: ZenColors.ink,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Read-only analytics consumes explicit local actions and approved domain outputs. No remote service, no LLM, no causal claims, no calories, no decimal weight.',
            style: _bodySmall,
          ),
        ],
      ),
    );
  }
}

class _MetricGroupCard extends StatelessWidget {
  const _MetricGroupCard({required this.group});

  final _MetricGroup group;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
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
          for (var i = 0; i < group.metrics.length; i++) ...[
            _MetricRow(metric: group.metrics[i]),
            if (i < group.metrics.length - 1)
              const Divider(height: 18, thickness: 1, color: ZenColors.line),
          ],
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({required this.metric});

  final _MetricSpec metric;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 68,
          child: Text(
            metric.id,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: ZenColors.brand,
              letterSpacing: 0.4,
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                metric.name,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: ZenColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${metric.unit} · ${metric.grain} · ${metric.coverage} coverage · sign ${metric.sign}',
                style: _bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InsightSampleCard extends StatelessWidget {
  const _InsightSampleCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: ZenColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('STRENGTH SESSIONS PER WEEK', style: _eyebrow),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: ZenColors.surfaceWarm,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: const Text(
                  'M-WRK-01',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: ZenColors.brand,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                '3',
                style: TextStyle(
                  fontFamily: _serif,
                  fontSize: 44,
                  height: 0.95,
                  fontWeight: FontWeight.w600,
                  color: ZenColors.ink,
                ),
              ),
              const SizedBox(width: 6),
              const Padding(
                padding: EdgeInsets.only(bottom: 5),
                child: Text('sessions', style: _bodySmall),
              ),
              const Spacer(),
              const Icon(Icons.north_east_rounded, color: ZenColors.success),
              const SizedBox(width: 4),
              const Flexible(
                child: Text(
                  'up vs 2 last week',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: ZenColors.success,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _Chip(label: 'Dec 21–27 · full week'),
              _Chip(label: 'baseline 2 · previous week'),
              _Chip(label: 'coverage 3 of 3 · complete'),
              _Chip(label: '3 action refs'),
              _Chip(label: '1 local context ref'),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            '“You logged 3 strength sessions this week; that is up from 2 last week. Coverage is complete.”',
            style: _bodySmall,
          ),
          const SizedBox(height: 6),
          const Text(
            'copy_key: insight.workout.sessions_vs_previous',
            style: TextStyle(
              fontSize: 11,
              color: ZenColors.muted,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: ZenColors.line),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 10.5, color: ZenColors.ink),
      ),
    );
  }
}

class _CodeCard extends StatelessWidget {
  const _CodeCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ZenColors.ink,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Text(
        '{\n'
        '  "schema_version": 1,\n'
        '  "metric_id": "M-WRK-01",\n'
        '  "value": 3, "unit": "sessions",\n'
        '  "baseline": {"kind": "previous_equal_length", "value": 2},\n'
        '  "direction": "up", "improvement_sign": "up",\n'
        '  "coverage": {"mode": "records", "observed": 3, "expected": 3,\n'
        '               "ratio": 1.0, "status": "complete"},\n'
        '  "display_state": "ready",\n'
        '  "copy_key": "insight.workout.sessions_vs_previous"\n'
        '}',
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 11,
          height: 1.4,
          color: Color(0xFFF7F3EA),
        ),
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
      'P1.10 contract v1.0 · accepted · synthetic contract preview · analytics engine not included',
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 10.5, color: ZenColors.muted),
    );
  }
}
