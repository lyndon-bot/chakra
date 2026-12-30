import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/zen_tokens.dart';
import 'analytics_contract_page.dart';
import 'exercise_library_page.dart';
import 'profile_analysis_page.dart';
import 'profile_store.dart';
import 'quotes_review_page.dart';
import 'repository_contract_page.dart';
import 'schema_review_page.dart';
import 'scoring_proposal_page.dart';
import 'taxonomy_data.dart';
import 'wiki_dataset_page.dart';

const _reviewBranch = String.fromEnvironment(
  'REVIEW_BRANCH',
  defaultValue: 'review/phase1-ci-wiki',
);
const _reviewCommit = String.fromEnvironment(
  'REVIEW_COMMIT',
  defaultValue: 'working tree',
);
const _serif = 'serif';
const _atlasUncovered = {'lower-back', 'serratus', 'ribs'};

String _groupLabel(String id) => _TaxonomyPageState._groupById[id]?.name ?? id;

class ZenGateReviewApp extends StatelessWidget {
  const ZenGateReviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Zen Monkey — Review Gate',
      debugShowCheckedModeBanner: false,
      theme: buildZenTheme(),
      home: const _GateHome(),
    );
  }
}

class _GateHome extends StatefulWidget {
  const _GateHome();

  @override
  State<_GateHome> createState() => _GateHomeState();
}

class _GateHomeState extends State<_GateHome> {
  int _tab = 2;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.spa_outlined, size: 20, color: ZenColors.brand),
            SizedBox(width: 8),
            Flexible(
              child: Text(
                'Zen Monkey',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Center(child: _GateBadge()),
          ),
        ],
      ),
      body: IndexedStack(
        index: _tab,
        children: [
          _OverviewPage(onOpenTab: (index) => setState(() => _tab = index)),
          const _TaxonomyPage(),
          const _AccountPage(),
          const _CiPage(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check),
            label: 'Contract',
          ),
          NavigationDestination(
            icon: Icon(Icons.category_outlined),
            selectedIcon: Icon(Icons.category),
            label: 'Taxonomy',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Account',
          ),
          NavigationDestination(
            icon: Icon(Icons.verified_outlined),
            selectedIcon: Icon(Icons.verified),
            label: 'CI',
          ),
        ],
      ),
    );
  }
}

class _OverviewPage extends StatelessWidget {
  const _OverviewPage({required this.onOpenTab});

  final ValueChanged<int> onOpenTab;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
      children: [
        const Text('PHASE 1 · REVIEW GATE', style: _eyebrow),
        const SizedBox(height: 6),
        const Text('The next approval', style: _display),
        const SizedBox(height: 8),
        const Text(
          'P1.4, P1.5, P1.7, P1.8, P1.9, and P1.10 are accepted: the local Drift schema, repository interfaces, aggregate-only baseline report, 62-quote library, D-06/D-08 scoring decisions, and analytics contract are merged to develop. P1.5, P1.7, and P1.9 were accepted on 2026-12-30 and merged as cc4f519 (release review-97a4d6d). Two review candidates are in this build: the P1.9 schema v2 migration (implemented on this review branch, pending approval) and the full P1.12 wiki content slice (897 exercises, 24 groups, 63 regions, 120 terms; review candidate, not approved). P1.12 final review, P2.12 runtime UI/search/hotlinks, and production seeding remain pending.',
          style: _body,
        ),
        const SizedBox(height: 8),
        const Text(
          'P1.8 quote library: 62 quotes across Zen/Buddhism, Greek philosophy, Stoicism, and pre-Qin Daoism, with English and Spanish renderings and commentary, original-language provenance, and tone review. Accepted (D-49) but not wired into F-006/P2.6 yet.',
          style: _body,
        ),
        const SizedBox(height: 14),
        _InspectCard(
          icon: Icons.storage_outlined,
          title: 'Open P1.4 local schema',
          detail:
              '34 tables, 27 indexes, 2 append-only triggers, and schema v2: daily logs, workout blocks/sets, exercise wiki, economy, usage events, and the v1 → v2 P1.9 migration (review candidate pending approval).',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const SchemaReviewPage()),
          ),
        ),
        const SizedBox(height: 4),
        _InspectCard(
          icon: Icons.format_quote_rounded,
          title: 'Open P1.8 quote library',
          detail:
              '62 quotes with EN/ES renderings and commentary, original-language provenance, source editions, licenses, and tone review. Accepted; not wired into F-006/P2.6 yet.',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const QuotesReviewPage()),
          ),
        ),
        const SizedBox(height: 4),
        _InspectCard(
          icon: Icons.account_tree_outlined,
          title: 'Open P1.5 repository interfaces',
          detail:
              'Accepted (cc4f519): 18 interfaces across 23 Dart libraries; one repository per aggregate root, shared LocalDate/LocalDayService rules, consent ownership, and imported-history exclusion. Interface-only — no Drift/SQL implementations; sleep/goal/analytics contracts include the P1.9 schema v2 fields.',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const RepositoryContractPage(),
            ),
          ),
        ),
        const SizedBox(height: 4),
        _InspectCard(
          icon: Icons.bar_chart_rounded,
          title: 'Open P1.7 baseline report',
          detail:
              'Accepted (cc4f519): aggregate-only baseline from 85 dated sessions, 19/24 groups, 28/85 sessions with cardio, parsed-load estimates, and weight direction only. No raw entries, no exact body weight, no runtime seed.',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const ProfileAnalysisPage(),
            ),
          ),
        ),
        const SizedBox(height: 4),
        _InspectCard(
          icon: Icons.calculate_outlined,
          title: 'Open P1.9 accepted decisions',
          detail:
              'Accepted (cc4f519): D-06/D-08 confirmed — 24 decision rows, 37 test cases, 2 accepted schema migrations implemented at schema v2 on this review branch (pending approval), and 5 resolved Approver questions. D-07 untouched.',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const ScoringProposalPage(),
            ),
          ),
        ),
        const SizedBox(height: 4),
        _InspectCard(
          icon: Icons.menu_book_outlined,
          title: 'Open P1.12 wiki dataset',
          detail:
              'Review candidate: 897 exercises, 24 groups, 63 regions, 120 terms; 2,691 exercise claims, 174 muscle claims, 120 term claims, 106 citations; 7/7 equipment families and 66/66 subtypes; 359 hotlink-enabled aliases of 938. Not approved; P2.12 UI/search/hotlink runtime and production seeding remain pending.',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const WikiDatasetPage()),
          ),
        ),
        const SizedBox(height: 4),
        _InspectCard(
          icon: Icons.analytics_outlined,
          title: 'Open accepted P1.10 analytics contract',
          detail:
              '18 metric IDs across 15 families, four window grains, coverage gates, the final insight object, and the accepted local UI-event model.',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const AnalyticsContractPage(),
            ),
          ),
        ),
        const SizedBox(height: 4),
        _InspectCard(
          icon: Icons.accessibility_new_rounded,
          title: 'Open exercise library',
          detail:
              'Browse 897 maps, how-to step guides and licensed movement illustrations, the monkey stage preview, Light/Steady/Hard effort tiers, same-target hot swaps, and Zen Coin practice rewards.',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const ExerciseLibraryPage(),
            ),
          ),
        ),
        const SizedBox(height: 4),
        _InspectCard(
          icon: Icons.palette_outlined,
          title: 'Open P1.13 visual system',
          detail:
              'The accepted seven-family palette, class shapes, body-area/block cues, evidence badges, wiki card, and hotlink treatment.',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const _VisualSystemPage()),
          ),
        ),
        const SizedBox(height: 18),
        const _MetricCard(),
        const SizedBox(height: 22),
        const _SectionTitle('Status'),
        const SizedBox(height: 10),
        const _StatusCard(
          icon: Icons.check_circle_rounded,
          tone: _StatusTone.good,
          title: 'P1.0 + P1.1–P1.3 accepted',
          detail: 'Merged to develop; Fivefold Garden review build included.',
        ),
        const _StatusCard(
          icon: Icons.check_circle_rounded,
          tone: _StatusTone.good,
          title: 'P1.6 CI + P1.11 contract accepted',
          detail:
              'Merged to develop; remote main/develop branch protection is still pending.',
        ),
        const _StatusCard(
          icon: Icons.lock_open_rounded,
          tone: _StatusTone.good,
          title: 'Starter profile data published',
          detail:
              'The approved starter JSON is bundled as the fallback; local imports stay on-device.',
        ),
        const _StatusCard(
          icon: Icons.palette_outlined,
          tone: _StatusTone.good,
          title: 'P1.13 visual system accepted',
          detail:
              'Merged to develop; equipment family colors + icons, class/body-area/block cues, and evidence badges are baseline.',
        ),
        const _StatusCard(
          icon: Icons.check_circle_rounded,
          tone: _StatusTone.good,
          title: 'Exercise-detail extension accepted',
          detail:
              'Merged as 725938e: all 897 maps, inferred early dates, group training progress, saved effort tiers, and hot swap.',
        ),
        const _StatusCard(
          icon: Icons.check_circle_rounded,
          tone: _StatusTone.good,
          title: 'How-to guides + monkey + Zen Coins accepted',
          detail:
              'Merged as cc1ae30: 897 step flows, 304 licensed RepDB illustrations, all-five monkey preview, and the final Zen Coin ledger/workout rewards.',
        ),
        const _StatusCard(
          icon: Icons.analytics_outlined,
          tone: _StatusTone.good,
          title: 'P1.10 analytics contract accepted',
          detail:
              'Merged as ed980e7: 18 metric IDs, coverage/window gates, insight object, local usage-event policy, and the P1.4 schema delta.',
        ),
        const _StatusCard(
          icon: Icons.storage_outlined,
          tone: _StatusTone.good,
          title: 'P1.4 local schema accepted',
          detail:
              'Accepted (D-48; cd47a5d): 34 Drift tables, 27 indexes, append-only ledger triggers, and frozen schema v1 snapshot. The P1.9 v1 → v2 migration is the current review candidate.',
        ),
        const _StatusCard(
          icon: Icons.format_quote_rounded,
          tone: _StatusTone.good,
          title: 'P1.8 quote library accepted',
          detail:
              'Accepted (D-49; 70959af): 62 quotes across 4 traditions with EN/ES renderings and commentary, original-language texts, source editions, licenses, and tone notes. Not wired into F-006/P2.6 yet.',
        ),
        const _StatusCard(
          icon: Icons.account_tree_outlined,
          tone: _StatusTone.good,
          title: 'P1.5 repository interfaces accepted',
          detail:
              'Accepted 2026-12-30 (cc4f519): 18 interfaces across 23 Dart libraries, shared LocalDate/LocalDayService and consent rules, no decimal weight API, no formulas in repositories, and append-only ledger boundaries. Interface-only: no production Drift/SQL implementations; no seed changes; sleep/goal/analytics contracts align with the P1.9 schema v2 fields.',
        ),
        const _StatusCard(
          icon: Icons.bar_chart_rounded,
          tone: _StatusTone.good,
          title: 'P1.7 baseline report accepted',
          detail:
              'Accepted 2026-12-30 (cc4f519): aggregate-only public starter report — 85 dated sessions (preliminary 84 reconciled), 18 inferred early sessions held apart, 19/24 groups, 28/85 sessions with cardio, 428/957 parsed sets-reps-load, 10 weight readings direction-only. Not an ANALYTICS report; no runtime seed; F-014 inactive.',
        ),
        const _StatusCard(
          icon: Icons.calculate_outlined,
          tone: _StatusTone.good,
          title: 'P1.9 D-06/D-08 decisions accepted',
          detail:
              'Accepted 2026-12-30 (cc4f519): D-06/D-08 confirmed — 24 decision rows, 37 test cases, 5 resolved Approver questions, and 2 accepted schema migrations now implemented at schema v2 on this review branch (pending approval): sleep_logs.recovery_feeling; goals metric_key/recurrence/status/completed_at. D-07 untouched.',
        ),
        const _StatusCard(
          icon: Icons.storage_outlined,
          tone: _StatusTone.normal,
          title: 'P1.9 schema v2 migration review candidate',
          detail:
              'Review candidate, not yet merged: explicit v1 → v2 migration adds sleep_logs.recovery_feeling and recovery_score checks plus goal metric/lifecycle fields; 34 tables, 27 indexes, 2 triggers, snapshots v1/v2, and a v1 → v2 migration test. Pending approval.',
        ),
        const _StatusCard(
          icon: Icons.menu_book_outlined,
          tone: _StatusTone.normal,
          title: 'P1.12 wiki dataset review candidate',
          detail:
              'Review candidate, not approved: 897 exercises, 24 groups, 63 regions, 120 terms; 2,691 exercise claims, 174 muscle claims, 120 term claims, 106 citations; 7/7 equipment families and 66/66 subtypes; 359 hotlink-enabled aliases of 938. All E4 exercise/term claims are draft; Approver/Exercise Scientist/Design/native-Spanish review, P2.12 UI/search/hotlinks, and production seeding remain pending.',
        ),
        const SizedBox(height: 24),
        const _SectionTitle('Contract at a glance'),
        const SizedBox(height: 10),
        const _GlanceCard(),
        const SizedBox(height: 24),
        const _SectionTitle('Inspect in this build'),
        const SizedBox(height: 10),
        _InspectCard(
          icon: Icons.storage_outlined,
          title: 'P1.4 local schema',
          detail:
              'The accepted P1.4 schema plus the schema v2 P1.9 migration candidate: table inventory, constraints, migrations, v1/v2 snapshots, and tests; no production data migration.',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const SchemaReviewPage()),
          ),
        ),
        _InspectCard(
          icon: Icons.analytics_outlined,
          title: 'P1.10 analytics',
          detail:
              'The accepted analytics contract: metrics, windows, coverage, insight object, usage context, and D-21 schema delta.',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const AnalyticsContractPage(),
            ),
          ),
        ),
        _InspectCard(
          icon: Icons.account_tree_outlined,
          title: 'P1.5 repository interfaces',
          detail:
              'The accepted interface-only contract: 18 interfaces, shared local-day/consent rules, no decimal weight API, the scope boundary, and sleep/goal/analytics fields aligned to schema v2.',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const RepositoryContractPage(),
            ),
          ),
        ),
        _InspectCard(
          icon: Icons.bar_chart_rounded,
          title: 'P1.7 baseline report',
          detail:
              'The accepted aggregate report: dated cadence, 24-group presence, cardio tokens, parsed-load caveat, and weight direction only.',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const ProfileAnalysisPage(),
            ),
          ),
        ),
        _InspectCard(
          icon: Icons.calculate_outlined,
          title: 'P1.9 accepted decisions',
          detail:
              'The accepted D-06/D-08 decision record: scoring, recovery, goals, weight, the two accepted migrations now applied at schema v2 on this review branch (pending approval), and five resolved Approver questions.',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const ScoringProposalPage(),
            ),
          ),
        ),
        _InspectCard(
          icon: Icons.menu_book_outlined,
          title: 'P1.12 wiki dataset',
          detail:
              'The review-candidate content slice: 897 exercises, 24 groups, 63 regions, 120 terms; claims, citations, aliases, completeness reports, deterministic generators, and validation tests.',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const WikiDatasetPage()),
          ),
        ),
        _InspectCard(
          icon: Icons.description_outlined,
          title: 'Contract',
          detail:
              'The P1.11 decisions, class/movement model, evidence rubric, and schema delta.',
          onTap: () => onOpenTab(0),
        ),
        _InspectCard(
          icon: Icons.category_outlined,
          title: 'Taxonomy',
          detail:
              'Browse all 63 regions and 24 groups; search includes the 89 retained aliases.',
          onTap: () => onOpenTab(1),
        ),
        _InspectCard(
          icon: Icons.accessibility_new_rounded,
          title: 'Exercise maps',
          detail:
              'Reference maps for all 897 exercises, target/supporting groups, growth, saved effort tiers, and hot swap.',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const ExerciseLibraryPage(),
            ),
          ),
        ),
        _InspectCard(
          icon: Icons.palette_outlined,
          title: 'Visual system',
          detail:
              'The P1.13 equipment, class, body-area, block, and evidence preview; synthetic layout only.',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const _VisualSystemPage()),
          ),
        ),
        _InspectCard(
          icon: Icons.person_outline_rounded,
          title: 'Account',
          detail:
              'Create a local review account; starter data is the fallback and local imports stay on-device.',
          onTap: () => onOpenTab(2),
        ),
        _InspectCard(
          icon: Icons.verified_outlined,
          title: 'CI',
          detail:
              'P1.6 local checks, the two required jobs, and the remaining remote action.',
          onTap: () => onOpenTab(3),
        ),
        const SizedBox(height: 24),
        const _SectionTitle('Source findings'),
        const SizedBox(height: 10),
        const _FindingsCard(),
        const SizedBox(height: 24),
        const _SectionTitle('What happens after this gate'),
        const SizedBox(height: 10),
        const _NextCard(),
        const SizedBox(height: 22),
        const _ReviewNote(
          text:
              'This build is the P-017 review artifact for the accepted P1.4 schema (D-48), P1.5 repository interfaces, P1.7 aggregate-only baseline report, P1.8 quote library (D-49), P1.9 D-06/D-08 accepted decisions, and P1.10 analytics contract. P1.5, P1.7, and P1.9 were accepted on 2026-12-30 and merged as cc4f519 (release review-97a4d6d). The current review candidates are the P1.9 schema v2 migration and the P1.12 wiki dataset content slice. The P1.9 schema v2 migration is implemented on this review branch pending approval and not yet merged: an explicit v1 → v2 upgrade adds sleep_logs.recovery_feeling, the recovery_score 0–100 check, and goals metric_key/recurrence/status/completed_at, with snapshots v1/v2 and a v1 → v2 migration test; 34 tables, 27 indexes, and 2 ledger triggers remain. The P1.12 wiki dataset is a review candidate, not approved: 897 exercises, 24 groups, 63 regions, 120 terms; 2,691 exercise claims, 174 muscle claims, 120 term claims, 106 citations; 7/7 equipment families and 66/66 subtypes; 359 hotlink-enabled aliases of 938. Exercise and term claims are E4 draft, and no E1–E3 exercise/term claims were fabricated. Approver, Exercise Scientist, Design, and native-Spanish review, P2.12 UI/search/hotlink runtime, and production seeding remain pending. P1.5 remains an interface-only contract: no production Drift/SQL implementations and no seed changes, while its sleep/goal/analytics contracts align with the schema v2 fields. P1.7 is aggregate-only public starter evidence: no raw entries, no exact body weight, no runtime seed, F-014 inactive, and it is not an ANALYTICS report or insight. P1.9 is the accepted decision record (docs/SCORING.md): D-06/D-08 are confirmed, D-07 is untouched, and all five Approver questions are resolved as recommended. P1.6 remote branch protection for main/develop is still pending, and P1.8 legal/credit and Spanish review remain release gates (docs/QUOTES.md). The accepted P1.4 schema and schema v2 migration candidate, P1.5 contracts, P1.7 report, P1.8 quote library (not yet wired into F-006/P2.6), P1.9 decisions, P1.10 analytics contract, P1.12 wiki dataset candidate, exercise library, how-to guides, monkey preview, and local Zen Coin ledger remain inspectable; production data is not seeded or migrated, and the analytics engine/insight cards remain later work. Local review data stays on this device; this review build has INTERNET permission for the review scope, while the production release remains offline.',
        ),
        const SizedBox(height: 14),
        const Center(child: _BuildLine()),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF324A3F), Color(0xFF1E2F2A)],
        ),
        boxShadow: [
          BoxShadow(
            color: ZenColors.ink.withValues(alpha: 0.18),
            blurRadius: 26,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'CANONICAL SCOPE · PINNED SOURCE',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.3,
                    color: Color(0xFFE9DDB6),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                ),
                child: const Text(
                  'muscle-map 1.2.2',
                  style: TextStyle(fontSize: 10, color: Color(0xFFE5E4D4)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Row(
            children: [
              _Metric(value: '897', label: 'exercises'),
              _MetricDivider(),
              _Metric(value: '63', label: 'regions'),
              _MetricDivider(),
              _Metric(value: '24', label: 'groups'),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            '61 muscle regions + 2 tendon regions · each region can belong to more than one group',
            style: TextStyle(
              fontSize: 11.5,
              height: 1.35,
              color: Color(0xFFD5DEC9),
            ),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontFamily: _serif,
              fontSize: 32,
              height: 1,
              fontWeight: FontWeight.w600,
              color: Color(0xFFF7F3EA),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 11.5, color: Color(0xFFCBD9C2)),
          ),
        ],
      ),
    );
  }
}

class _MetricDivider extends StatelessWidget {
  const _MetricDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 42,
      margin: const EdgeInsets.only(right: 16),
      color: Colors.white.withValues(alpha: 0.14),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.icon,
    required this.tone,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final _StatusTone tone;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final color = switch (tone) {
      _StatusTone.good => ZenColors.success,
      _StatusTone.normal => ZenColors.brand,
      _StatusTone.muted => ZenColors.muted,
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: ZenColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: ZenColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: ZenColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum _StatusTone { good, normal, muted }

class _GlanceCard extends StatelessWidget {
  const _GlanceCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 14, 15, 4),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: ZenColors.line),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _GlanceRow(
            label: '5 exercise classes',
            detail: 'compound · isolation · cardio · mobility · balance',
          ),
          _GlanceRow(
            label: '7 equipment families',
            detail:
                'machine · free weights · weighted · bodyweight · bands · cardio · conditioning',
          ),
          _GlanceRow(
            label: 'Claim-level E1–E4',
            detail:
                'A single exercise has no overall evidence grade. E1–E3 need 1 journal + 1 institutional source; E4 may omit them.',
          ),
          _GlanceRow(
            label: '3 workout structures',
            detail:
                'straight set · superset · circuit; exercise class is never a block type. Rounds and target sets must agree.',
          ),
          _GlanceRow(
            label: '19 movement patterns',
            detail:
                'squat, hinge, pushes, pulls, carry, rotation/anti-rotation, locomotion, jump, throw, stretch, balance, joint action, other',
          ),
        ],
      ),
    );
  }
}

class _GlanceRow extends StatelessWidget {
  const _GlanceRow({required this.label, required this.detail});

  final String label;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: ZenColors.ink,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: Text(
              detail,
              style: const TextStyle(
                fontSize: 11.5,
                height: 1.35,
                color: ZenColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InspectCard extends StatelessWidget {
  const _InspectCard({
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ZenColors.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 9),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: ZenColors.line),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: ZenColors.surfaceWarm,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 19, color: ZenColors.brand),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: ZenColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        color: ZenColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 18,
                color: ZenColors.brand,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FindingsCard extends StatelessWidget {
  const _FindingsCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: ZenColors.line),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Finding(
            text:
                '77 region-group memberships across 63 regions and 24 groups. 14 regions belong to two groups.',
          ),
          _Finding(
            text:
                '3 regions have no source exercise association: intercostals, iliotibial-band, achilles-tendon.',
            warn: true,
          ),
          _Finding(
            text:
                '137 formerly null-equipment source exercises are resolved with provenance; 37 medium-confidence calls remain flagged for review.',
            warn: true,
          ),
          _Finding(
            text:
                '89 source aliases retained. “obliques” is the only slug shared by a region and a group; typed refs resolve it.',
          ),
          _Finding(
            text:
                'Group expansion is deterministic: direct region tokens win over group-derived weights.',
          ),
        ],
      ),
    );
  }
}

class _Finding extends StatelessWidget {
  const _Finding({required this.text, this.warn = false});

  final String text;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Icon(
              warn ? Icons.warning_amber_rounded : Icons.circle,
              size: warn ? 15 : 7,
              color: warn ? ZenColors.warning : ZenColors.gold,
            ),
          ),
          const SizedBox(width: 8),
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

class _NextCard extends StatelessWidget {
  const _NextCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ZenColors.line),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _NextRow(
            number: '01',
            text:
                'P1.4 schema (D-48), P1.5 repository interfaces, P1.7 baseline report, P1.8 quote library (D-49), P1.9 D-06/D-08 decisions, and P1.10 analytics are accepted and merged.',
          ),
          _NextRow(
            number: '02',
            text:
                'Current review candidates: the P1.9 schema v2 migration (implemented at schema v2 on this review branch, with explicit v1 → v2 migration, snapshots v1/v2, and a migration test; pending approval, not yet merged) and the P1.12 wiki dataset content slice (897 exercises, 24 groups, 63 regions, 120 terms; review candidate, not approved).',
          ),
          _NextRow(
            number: '03',
            text:
                'Pending deliverables: P1.12 Approver/Exercise Scientist/Design/native-Spanish review, P2.12 UI/search/hotlink runtime, and production seeding; P1.8 F-006/P2.6 wiring / quote-table seeding; and P1.8 legal/credit plus Spanish review for the quote library.',
          ),
          _NextRow(
            number: '04',
            text:
                'P1.6: apply GitHub branch protection for main and develop when admin access is available (remote protection still pending).',
          ),
        ],
      ),
    );
  }
}

class _NextRow extends StatelessWidget {
  const _NextRow({required this.number, required this.text});

  final String number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            number,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
              color: ZenColors.brand,
            ),
          ),
          const SizedBox(width: 10),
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

class _TaxonomyPage extends StatefulWidget {
  const _TaxonomyPage();

  @override
  State<_TaxonomyPage> createState() => _TaxonomyPageState();
}

class _TaxonomyPageState extends State<_TaxonomyPage> {
  final _controller = TextEditingController();
  String _query = '';
  String? _selectedGroup;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static final _groupById = {for (final group in reviewGroups) group.id: group};

  List<_RegionResult> get _results {
    final query = _query.trim().toLowerCase();
    final list = <_RegionResult>[];
    for (final region in reviewRegions) {
      if (_selectedGroup != null && !region.groups.contains(_selectedGroup)) {
        continue;
      }
      if (query.isEmpty) {
        list.add(_RegionResult(region));
        continue;
      }
      final directMatch =
          region.id.toLowerCase().contains(query) ||
          region.canonicalName.toLowerCase().contains(query) ||
          region.shortName.toLowerCase().contains(query);
      String? matchedAlias;
      if (!directMatch) {
        for (final alias in region.aliases) {
          if (alias.toLowerCase().contains(query)) {
            matchedAlias = alias;
            break;
          }
        }
      }
      if (matchedAlias == null && !directMatch) {
        for (final groupId in region.groups) {
          final group = _groupById[groupId];
          if (group == null) continue;
          if (group.name.toLowerCase().contains(query) ||
              group.id.toLowerCase().contains(query)) {
            matchedAlias = null;
            break;
          }
          for (final alias in group.aliases) {
            if (alias.toLowerCase().contains(query)) {
              matchedAlias = alias;
              break;
            }
          }
          if (matchedAlias != null) break;
        }
      }
      final groupNameMatch = region.groups.any((groupId) {
        final group = _groupById[groupId];
        return group != null &&
            (group.name.toLowerCase().contains(query) ||
                group.id.toLowerCase().contains(query));
      });
      if (directMatch || matchedAlias != null || groupNameMatch) {
        list.add(_RegionResult(region, matchedAlias));
      }
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('CANONICAL TAXONOMY', style: _eyebrow),
              const SizedBox(height: 6),
              const Text('63 regions, one map', style: _display),
              const SizedBox(height: 6),
              const Text(
                'Browse every P1.11 region. Search includes display names and the 89 retained source aliases; these are reference data, not the P1.12 wiki dataset.',
                style: _bodySmall,
              ),
              const SizedBox(height: 6),
              const Text(
                'Group art: Ryan Graves, CC BY 4.0, via flutter_body_atlas. 21 of 24 groups have atlas layers; lower-back, serratus and ribs are marked pending.',
                style: TextStyle(
                  fontSize: 11,
                  height: 1.35,
                  color: ZenColors.muted,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _controller,
                textInputAction: TextInputAction.search,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: 'Search region, group, or alias',
                  hintStyle: const TextStyle(
                    fontSize: 13.5,
                    color: ZenColors.muted,
                  ),
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _controller.clear();
                            setState(() => _query = '');
                          },
                        ),
                  filled: true,
                  fillColor: ZenColors.surface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: ZenColors.line),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: ZenColors.brand,
                      width: 1.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _GroupFilterChip(
                      label: 'All (${reviewRegions.length})',
                      selected: _selectedGroup == null,
                      onTap: () => setState(() => _selectedGroup = null),
                    ),
                    for (final group in reviewGroups)
                      _GroupFilterChip(
                        label: group.name,
                        selected: _selectedGroup == group.id,
                        onTap: () => setState(() => _selectedGroup = group.id),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Showing ${results.length} of ${reviewRegions.length} regions',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: ZenColors.muted,
                      ),
                    ),
                  ),
                  if (_selectedGroup != null || _query.isNotEmpty)
                    TextButton(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: () {
                        _controller.clear();
                        setState(() {
                          _query = '';
                          _selectedGroup = null;
                        });
                      },
                      child: const Text('Clear filters'),
                    ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: results.isEmpty
              ? const _EmptyRegions()
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                  itemCount: results.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 9),
                  itemBuilder: (_, index) =>
                      _RegionCard(result: results[index]),
                ),
        ),
      ],
    );
  }
}

class _RegionResult {
  const _RegionResult(this.region, [this.matchedAlias]);

  final ReviewRegion region;
  final String? matchedAlias;
}

class _GroupFilterChip extends StatelessWidget {
  const _GroupFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        selectedColor: ZenColors.surfaceWarm,
        backgroundColor: ZenColors.surface,
        side: BorderSide(color: selected ? ZenColors.gold : ZenColors.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
        labelStyle: TextStyle(
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: ZenColors.ink,
        ),
      ),
    );
  }
}

class _RegionCard extends StatelessWidget {
  const _RegionCard({required this.result});

  final _RegionResult result;

  @override
  Widget build(BuildContext context) {
    final region = result.region;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 12, 12),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: ZenColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  region.shortName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: ZenColors.ink,
                  ),
                ),
                if (region.canonicalName != region.shortName) ...[
                  const SizedBox(height: 2),
                  Text(
                    region.canonicalName,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.3,
                      color: ZenColors.muted,
                    ),
                  ),
                ],
                const SizedBox(height: 3),
                Text(
                  region.id,
                  style: const TextStyle(
                    fontSize: 11,
                    letterSpacing: 0.2,
                    color: ZenColors.muted,
                  ),
                ),
                if (region.tissue == 'Tendon' || region.noSourceExercise) ...[
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 5,
                    runSpacing: 5,
                    children: [
                      if (region.tissue == 'Tendon')
                        const _MiniBadge(
                          label: 'Tendon',
                          tone: _MiniTone.normal,
                        ),
                      if (region.noSourceExercise)
                        const _MiniBadge(
                          label: 'No source exercise',
                          tone: _MiniTone.warn,
                        ),
                    ],
                  ),
                ],
                if (result.matchedAlias != null) ...[
                  const SizedBox(height: 7),
                  Text(
                    'Matched alias: ${result.matchedAlias}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: ZenColors.brand,
                    ),
                  ),
                ],
                const SizedBox(height: 9),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final groupId in region.groups)
                      _GroupTag(
                        label: _groupLabel(groupId),
                        primary: groupId == region.primaryGroup,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          _GroupThumbnail(groupId: region.primaryGroup),
        ],
      ),
    );
  }
}

class _GroupThumbnail extends StatelessWidget {
  const _GroupThumbnail({required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context) {
    final groupName = _groupLabel(groupId);
    final uncovered = _atlasUncovered.contains(groupId);
    return SizedBox(
      width: 60,
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => showDialog<void>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: Text(groupName),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: 360,
                      child: SvgPicture.asset(
                        'assets/taxonomy/group_$groupId.svg',
                        fit: BoxFit.contain,
                        semanticsLabel: 'Muscle group diagram: $groupName',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      uncovered
                          ? 'No direct layer in flutter_body_atlas 0.2.3 yet; this is a placeholder body view.'
                          : 'Group art from flutter_body_atlas. Tap the image on any card to review it larger.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: ZenColors.muted,
                      ),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: const Text('Close'),
                  ),
                ],
              ),
            ),
            child: SizedBox(
              height: 98,
              child: SvgPicture.asset(
                'assets/taxonomy/group_$groupId.svg',
                fit: BoxFit.contain,
                semanticsLabel: 'Muscle group diagram: $groupName',
              ),
            ),
          ),
          if (uncovered) ...[
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF4DD),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: ZenColors.gold.withValues(alpha: 0.45),
                ),
              ),
              child: const Text(
                'Atlas pending',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                  color: ZenColors.warning,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

enum _MiniTone { normal, warn }

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({required this.label, required this.tone});

  final String label;
  final _MiniTone tone;

  @override
  Widget build(BuildContext context) {
    final color = tone == _MiniTone.warn ? ZenColors.warning : ZenColors.brand;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _GroupTag extends StatelessWidget {
  const _GroupTag({required this.label, required this.primary});

  final String label;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: primary ? ZenColors.surfaceWarm : ZenColors.paper,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: primary
              ? ZenColors.gold.withValues(alpha: 0.55)
              : ZenColors.line,
        ),
      ),
      child: Text(
        primary ? '$label · primary' : label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: ZenColors.ink,
        ),
      ),
    );
  }
}

class _EmptyRegions extends StatelessWidget {
  const _EmptyRegions();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.search_off_rounded,
              size: 36,
              color: ZenColors.muted,
            ),
            const SizedBox(height: 10),
            const Text(
              'No matching regions',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: ZenColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Try an id, a group name, or a retained alias such as “lats” or “quads”.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: ZenColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountPage extends StatefulWidget {
  const _AccountPage();

  @override
  State<_AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<_AccountPage> {
  final _store = ReviewLocalStore();
  final _nameController = TextEditingController();
  final _passcodeController = TextEditingController();
  final _confirmController = TextEditingController();

  ReviewLocalAccount? _account;
  ReviewProfileData? _profile;
  bool _loading = true;
  bool _signedIn = false;
  bool _profileLoading = false;
  bool _usingStarter = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAccount();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _passcodeController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _loadAccount() async {
    final account = await _store.loadAccount();
    if (!mounted) return;
    setState(() {
      _account = account;
      _loading = false;
    });
  }

  Future<void> _createAccount() async {
    final name = _nameController.text.trim();
    final passcode = _passcodeController.text;
    final confirm = _confirmController.text;
    if (name.length < 2) {
      setState(() => _error = 'Enter a display name of at least 2 characters.');
      return;
    }
    if (!RegExp(r'^\d{4,8}$').hasMatch(passcode)) {
      setState(() => _error = 'Use a 4–8 digit passcode.');
      return;
    }
    if (passcode != confirm) {
      setState(() => _error = 'The passcodes do not match.');
      return;
    }
    try {
      final account = await _store.createAccount(
        displayName: name,
        passcode: passcode,
      );
      if (!mounted) return;
      _passcodeController.clear();
      _confirmController.clear();
      setState(() {
        _account = account;
        _signedIn = true;
        _error = null;
      });
      await _loadProfile();
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'The local account could not be created.');
    }
  }

  Future<void> _signIn() async {
    final account = _account;
    if (account == null) return;
    final ok = await _store.verifyPasscode(account, _passcodeController.text);
    if (!mounted) return;
    if (!ok) {
      setState(
        () => _error = 'That passcode does not match this local account.',
      );
      return;
    }
    _passcodeController.clear();
    setState(() {
      _signedIn = true;
      _error = null;
    });
    await _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _profileLoading = true);
    var profile = await _store.loadProfile();
    var usingStarter = false;
    if (profile == null) {
      profile = await _store.loadStarterProfile();
      usingStarter = profile != null;
    }
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _profileLoading = false;
      _usingStarter = usingStarter;
    });
  }

  Future<void> _importProfile() async {
    try {
      final selection = await openFile();
      if (selection == null || !mounted) return;
      final bytes = await selection.readAsBytes();
      final imported = await _store.importProfileBytes(bytes);
      if (!mounted) return;
      if (_signedIn) {
        setState(() {
          _profile = imported;
          _usingStarter = false;
        });
      }
      final count = imported.sessions.length;
      final message = _signedIn
          ? (count == 0
                ? 'Local profile imported.'
                : 'Local profile imported: $count dated sessions.')
          : 'Local profile imported. Unlock or create your review account to view it.';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    } on FormatException {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'That file could not be imported. Choose the local profile mapping JSON.',
            ),
          ),
        );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('The local profile file could not be read.'),
          ),
        );
    }
  }

  void _signOut() {
    setState(() {
      _signedIn = false;
      _profile = null;
      _usingStarter = false;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: Text(
          'Loading local account…',
          style: TextStyle(fontSize: 13, color: ZenColors.muted),
        ),
      );
    }
    if (_account == null) {
      return _AccountCreateView(
        nameController: _nameController,
        passcodeController: _passcodeController,
        confirmController: _confirmController,
        error: _error,
        onCreate: _createAccount,
        onImport: _importProfile,
      );
    }
    if (!_signedIn) {
      return _AccountSignInView(
        account: _account!,
        passcodeController: _passcodeController,
        error: _error,
        onSignIn: _signIn,
        onImport: _importProfile,
      );
    }
    return _ProfileView(
      account: _account!,
      profile: _profile,
      profileLoading: _profileLoading,
      usingStarter: _usingStarter,
      onSignOut: _signOut,
      onImport: _importProfile,
    );
  }
}

class _AccountCreateView extends StatelessWidget {
  const _AccountCreateView({
    required this.nameController,
    required this.passcodeController,
    required this.confirmController,
    required this.error,
    required this.onCreate,
    required this.onImport,
  });

  final TextEditingController nameController;
  final TextEditingController passcodeController;
  final TextEditingController confirmController;
  final String? error;
  final VoidCallback onCreate;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
      children: [
        const Text('LOCAL REVIEW ACCOUNT', style: _eyebrow),
        const SizedBox(height: 6),
        const Text('Your own local sign-in', style: _display),
        const SizedBox(height: 8),
        const Text(
          'Create an account on this device to see the workout history you supplied. There is no server, no account sync, and no password recovery.',
          style: _body,
        ),
        const SizedBox(height: 18),
        const _ReviewNote(
          text:
              'This is a review-only local account, not a production sign-in. This profile review build has INTERNET permission for the review scope, while this account and profile preview make no network calls; bulk use remains offline.',
        ),
        const SizedBox(height: 18),
        _FormCard(
          children: [
            _AccountTextField(
              controller: nameController,
              label: 'Display name',
              hint: 'How should this account greet you?',
              icon: Icons.person_outline_rounded,
              textInputAction: TextInputAction.next,
              maxLength: 40,
            ),
            const SizedBox(height: 12),
            _AccountTextField(
              controller: passcodeController,
              label: '4–8 digit passcode',
              hint: 'Used only to unlock this local account',
              icon: Icons.lock_outline_rounded,
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(8),
              ],
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            _AccountTextField(
              controller: confirmController,
              label: 'Confirm passcode',
              hint: 'Re-enter the passcode',
              icon: Icons.lock_outline_rounded,
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(8),
              ],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => onCreate(),
            ),
            if (error != null) ...[
              const SizedBox(height: 10),
              Text(
                error!,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: ZenColors.error,
                ),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onCreate,
                child: const Text('Create local account'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _ImportProfileAction(onImport: onImport),
        const SizedBox(height: 12),
        const Text(
          'The profile file is loaded from this device only. No health data leaves this device.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11.5, color: ZenColors.muted),
        ),
      ],
    );
  }
}

class _AccountSignInView extends StatelessWidget {
  const _AccountSignInView({
    required this.account,
    required this.passcodeController,
    required this.error,
    required this.onSignIn,
    required this.onImport,
  });

  final ReviewLocalAccount account;
  final TextEditingController passcodeController;
  final String? error;
  final VoidCallback onSignIn;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
      children: [
        const Text('LOCAL REVIEW ACCOUNT', style: _eyebrow),
        const SizedBox(height: 6),
        Text('Welcome back, ${account.displayName}', style: _display),
        const SizedBox(height: 8),
        const Text(
          'Enter the local passcode to unlock the imported history on this device.',
          style: _body,
        ),
        const SizedBox(height: 18),
        _FormCard(
          children: [
            _AccountTextField(
              controller: passcodeController,
              label: 'Passcode',
              hint: 'Local account passcode',
              icon: Icons.lock_outline_rounded,
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(8),
              ],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => onSignIn(),
            ),
            if (error != null) ...[
              const SizedBox(height: 10),
              Text(
                error!,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: ZenColors.error,
                ),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onSignIn,
                child: const Text('Unlock local account'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _ImportProfileAction(onImport: onImport),
        const SizedBox(height: 12),
        const _ReviewNote(
          text:
              'This local account has no network recovery. The imported profile data remains on this device and is unlocked only here.',
        ),
      ],
    );
  }
}

class _ImportProfileAction extends StatelessWidget {
  const _ImportProfileAction({required this.onImport});

  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedButton.icon(
          onPressed: onImport,
          icon: const Icon(Icons.file_open_outlined, size: 18),
          label: const Text('Import local data file'),
        ),
        const SizedBox(height: 4),
        const Text(
          'Choose a local profile mapping JSON. It stays on this device and is never uploaded.',
          style: TextStyle(fontSize: 11.5, color: ZenColors.muted),
        ),
      ],
    );
  }
}

class _FormCard extends StatelessWidget {
  const _FormCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: ZenColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}

class _AccountTextField extends StatelessWidget {
  const _AccountTextField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.obscureText = false,
    this.keyboardType,
    this.inputFormatters,
    this.textInputAction,
    this.maxLength,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction? textInputAction;
  final int? maxLength;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: ZenColors.ink,
          ),
        ),
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          textInputAction: textInputAction,
          maxLength: maxLength,
          onSubmitted: onSubmitted,
          autocorrect: !obscureText,
          enableSuggestions: !obscureText,
          decoration: InputDecoration(
            counterText: '',
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 13, color: ZenColors.muted),
            prefixIcon: Icon(icon, size: 19),
            filled: true,
            fillColor: ZenColors.paper,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: ZenColors.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: ZenColors.brand, width: 1.4),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileView extends StatelessWidget {
  const _ProfileView({
    required this.account,
    required this.profile,
    required this.profileLoading,
    required this.usingStarter,
    required this.onSignOut,
    required this.onImport,
  });

  final ReviewLocalAccount account;
  final ReviewProfileData? profile;
  final bool profileLoading;
  final bool usingStarter;
  final VoidCallback onSignOut;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    final data = profile;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
      children: [
        const Text('MY REVIEW DATA', style: _eyebrow),
        const SizedBox(height: 6),
        Text(account.displayName, style: _display),
        const SizedBox(height: 6),
        Row(
          children: [
            const Icon(
              Icons.lock_outline_rounded,
              size: 15,
              color: ZenColors.brand,
            ),
            const SizedBox(width: 5),
            const Expanded(
              child: Text(
                'Local review account · signed in on this device',
                style: TextStyle(fontSize: 12.5, color: ZenColors.muted),
              ),
            ),
            TextButton(onPressed: onSignOut, child: const Text('Sign out')),
          ],
        ),
        const SizedBox(height: 6),
        _ImportProfileAction(onImport: onImport),
        if (usingStarter) ...[
          const SizedBox(height: 8),
          const _ReviewNote(
            text:
                'Starter data is loaded from the app bundle. Import a local file to replace it on this device; the import stays local-only.',
          ),
        ],
        const SizedBox(height: 10),
        if (profileLoading)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: Text(
                'Loading local profile…',
                style: TextStyle(fontSize: 13, color: ZenColors.muted),
              ),
            ),
          )
        else if (data == null)
          const _ReviewNote(
            text:
                'No local profile file is loaded yet. The imported history is read from this device only; the review gate does not ship the raw journal in the APK.',
          )
        else
          ..._profileSections(context, data),
        const SizedBox(height: 14),
        const Center(child: _BuildLine()),
      ],
    );
  }

  List<Widget> _profileSections(BuildContext context, ReviewProfileData data) {
    final meta = data.meta;
    return [
      _ReviewNote(
        text:
            'Review-only preview: session-level mapping from the supplied journal, provisionally grouped into the canonical 24 muscle groups. ${meta.sourceNote}',
      ),
      if (meta.datedSessionNote.isNotEmpty) ...[
        const SizedBox(height: 10),
        _ReviewNote(text: meta.datedSessionNote),
      ],
      const SizedBox(height: 16),
      _ProfileSummary(data: data),
      const SizedBox(height: 12),
      _InspectCard(
        icon: Icons.accessibility_new_rounded,
        title: 'Open exercise library',
        detail:
            'Body maps, how-to step guides, licensed diagrams, monkey preview, Zen Coins, training growth, saved tiers, and hot swap for all 897 exercises.',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ExerciseLibraryPage(
              profile: data,
              profileLabel: usingStarter
                  ? 'Approved starter journal'
                  : 'Your local review journal',
            ),
          ),
        ),
      ),
      const SizedBox(height: 16),
      if (data.topGroups.isNotEmpty) ...[
        const _SectionTitle('Most-mapped groups'),
        const SizedBox(height: 8),
        _TopGroups(groups: data.topGroups),
        const SizedBox(height: 18),
      ],
      if (data.inferredSessions.isNotEmpty) ...[
        const _SectionTitle('Inferred early sessions'),
        const SizedBox(height: 4),
        Text(
          meta.inferredEarlyDateRange.isEmpty
              ? 'Best-guess dates for the early pages.'
              : '${data.inferredSessions.length} sessions · best-guess dates ${meta.inferredEarlyDateRange} · ${meta.inferredEarlyConfidence.isEmpty ? 'low' : meta.inferredEarlyConfidence} confidence.',
          style: const TextStyle(fontSize: 12, color: ZenColors.muted),
        ),
        if (meta.inferredEarlyNote.isNotEmpty) ...[
          const SizedBox(height: 6),
          _ReviewNote(text: meta.inferredEarlyNote),
        ],
        const SizedBox(height: 10),
        for (final session in data.inferredSessions) ...[
          _SessionCard(session: session, inferred: true),
          const SizedBox(height: 9),
        ],
      ],
      const _SectionTitle('Dated sessions'),
      const SizedBox(height: 4),
      const Text(
        'Tap a session to see its logged lines and provisional group mapping.',
        style: TextStyle(fontSize: 12, color: ZenColors.muted),
      ),
      const SizedBox(height: 10),
      for (final session in data.sessions) ...[
        _SessionCard(session: session),
        const SizedBox(height: 9),
      ],
      if (data.undatedEntries.isNotEmpty && data.inferredSessions.isEmpty) ...[
        const SizedBox(height: 8),
        const _SectionTitle('Undated early pages'),
        const SizedBox(height: 4),
        Text(
          'Pages ${meta.undatedPages}: ${data.undatedEntries.length} raw lines before the first dated session. These are not assigned to a calendar date.',
          style: const TextStyle(fontSize: 12, color: ZenColors.muted),
        ),
        const SizedBox(height: 10),
        _SessionCard(
          session: ReviewSession(
            dateLabel: 'Undated',
            focus: 'Early pages ${meta.undatedPages}',
            entries: data.undatedEntries,
          ),
          undated: true,
        ),
      ],
    ];
  }
}

class _ProfileSummary extends StatelessWidget {
  const _ProfileSummary({required this.data});

  final ReviewProfileData data;

  @override
  Widget build(BuildContext context) {
    final meta = data.meta;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: ZenColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(meta.title, style: _cardTitle),
          const SizedBox(height: 6),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _ProfileStat(
                value: '${meta.datedSessions}',
                label: 'dated sessions',
              ),
              if (data.inferredSessions.isNotEmpty)
                _ProfileStat(
                  value: '${data.inferredSessions.length}',
                  label: 'inferred early',
                ),
              _ProfileStat(
                value: '${meta.mappedExerciseEntries}',
                label: 'mapped exercise lines',
              ),
              _ProfileStat(
                value: '${meta.groupCount}/24',
                label: 'groups used',
              ),
              _ProfileStat(
                value: '${meta.bodyWeightReadingCount}',
                label: 'weight readings',
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Body-weight trend: ${meta.bodyWeightDirection}. Exact body-weight values are hidden; weight is shown as a trend/range band only.',
            style: const TextStyle(
              fontSize: 12,
              height: 1.35,
              color: ZenColors.muted,
            ),
          ),
          if (meta.yearInferred) ...[
            const SizedBox(height: 4),
            Text(
              meta.yearNote.isEmpty
                  ? 'The journal does not record a year; the displayed year is inferred.'
                  : meta.yearNote,
              style: const TextStyle(
                fontSize: 12,
                height: 1.35,
                color: ZenColors.muted,
              ),
            ),
          ] else if (!meta.yearRecorded) ...[
            const SizedBox(height: 4),
            const Text(
              'The journal does not record a year; dates are month/day labels only.',
              style: TextStyle(
                fontSize: 12,
                height: 1.35,
                color: ZenColors.muted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontFamily: _serif,
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: ZenColors.ink,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, color: ZenColors.muted),
        ),
      ],
    );
  }
}

class _TopGroups extends StatelessWidget {
  const _TopGroups({required this.groups});

  final List<ReviewTopGroup> groups;

  @override
  Widget build(BuildContext context) {
    final show = groups.take(10).toList();
    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: [
        for (final group in show)
          _ProfileGroupChip(label: '${_groupLabel(group.id)} · ${group.count}'),
      ],
    );
  }
}

class _InferredBadge extends StatelessWidget {
  const _InferredBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: ZenColors.line),
      ),
      child: const Text(
        'INFERRED',
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: ZenColors.ink,
        ),
      ),
    );
  }
}

class _SessionCard extends StatefulWidget {
  const _SessionCard({
    required this.session,
    this.undated = false,
    this.inferred = false,
  });

  final ReviewSession session;
  final bool undated;
  final bool inferred;

  @override
  State<_SessionCard> createState() => _SessionCardState();
}

class _SessionCardState extends State<_SessionCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final allGroups = <String>{};
    for (final entry in session.entries) {
      allGroups.addAll(entry.groups);
    }
    final shownGroups = allGroups.take(5).toList();
    return Container(
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: ZenColors.line),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(19),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                session.dateLabel,
                                style: const TextStyle(
                                  fontFamily: _serif,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  color: ZenColors.ink,
                                ),
                              ),
                            ),
                            if (widget.inferred) ...[
                              const SizedBox(width: 8),
                              const _InferredBadge(),
                            ],
                          ],
                        ),
                        if (session.focus.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            session.focus,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: ZenColors.muted,
                            ),
                          ),
                        ],
                        const SizedBox(height: 4),
                        Text(
                          '${session.mappedCount} mapped · ${session.entries.length} logged lines',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: ZenColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: ZenColors.muted,
                  ),
                ],
              ),
            ),
          ),
          if (shownGroups.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 5,
                  runSpacing: 5,
                  children: [
                    for (final group in shownGroups)
                      _ProfileGroupChip(label: _groupLabel(group)),
                    if (allGroups.length > shownGroups.length)
                      _ProfileGroupChip(
                        label: '+${allGroups.length - shownGroups.length}',
                      ),
                  ],
                ),
              ),
            ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(height: 14, color: ZenColors.line),
                  for (final entry in session.entries)
                    _ProfileEntry(entry: entry),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ProfileEntry extends StatelessWidget {
  const _ProfileEntry({required this.entry});

  final ReviewEntry entry;

  @override
  Widget build(BuildContext context) {
    if (entry.kind == 'header') {
      return Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 4),
        child: Text(
          entry.raw.toUpperCase(),
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.9,
            color: ZenColors.brand,
          ),
        ),
      );
    }
    if (entry.kind == 'note') {
      return Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Text(
          entry.raw,
          style: const TextStyle(
            fontSize: 12,
            height: 1.35,
            color: ZenColors.muted,
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            entry.raw,
            style: const TextStyle(
              fontSize: 13,
              height: 1.35,
              color: ZenColors.ink,
            ),
          ),
          if (entry.groups.isNotEmpty) ...[
            const SizedBox(height: 5),
            Wrap(
              spacing: 5,
              runSpacing: 5,
              children: [
                for (final group in entry.groups)
                  _ProfileGroupChip(label: _groupLabel(group)),
              ],
            ),
          ],
          if (entry.tags.isNotEmpty) ...[
            const SizedBox(height: 5),
            Wrap(
              spacing: 5,
              runSpacing: 5,
              children: [
                for (final tag in entry.tags)
                  _ProfileGroupChip(
                    label: tag == 'cardio'
                        ? 'Cardio'
                        : (tag == 'mobility' ? 'Mobility' : tag),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ProfileGroupChip extends StatelessWidget {
  const _ProfileGroupChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: ZenColors.line),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: ZenColors.ink,
        ),
      ),
    );
  }
}

class _CiPage extends StatelessWidget {
  const _CiPage();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
      children: [
        const Text('P1.6 · CONTINUOUS INTEGRATION', style: _eyebrow),
        const SizedBox(height: 6),
        const Text('Two CI jobs, one rule', style: _display),
        const SizedBox(height: 8),
        const Text(
          'The workflow is local-ready. GitHub checks and branch protection still require a repository administrator and a push.',
          style: _body,
        ),
        const SizedBox(height: 18),
        const _RemoteNotice(),
        const SizedBox(height: 20),
        const _SectionTitle('Workflow jobs'),
        const SizedBox(height: 10),
        const _CiJobCard(
          title: 'Analyze and test',
          detail:
              'Flutter 3.41.9 / JDK 17, enforce the committed lockfile, then flutter analyze and flutter test.',
          icon: Icons.fact_check_outlined,
        ),
        const _CiJobCard(
          title: 'Release manifest audit',
          detail:
              'Builds the release APK, dumps permissions, and fails if android.permission.INTERNET is present (D-34).',
          icon: Icons.verified_user_outlined,
        ),
        const SizedBox(height: 20),
        const _SectionTitle('Local evidence'),
        const SizedBox(height: 10),
        const _EvidenceList(),
        const SizedBox(height: 20),
        const _SectionTitle('Still required on GitHub'),
        const SizedBox(height: 10),
        const _RemoteChecklist(),
        const SizedBox(height: 20),
        const _ReviewNote(
          text:
              'This CI workflow has not run on GitHub yet. The only applied evidence is the local verification shown above; the review branch has not been pushed.',
        ),
        const SizedBox(height: 14),
        const Center(child: _BuildLine()),
      ],
    );
  }
}

class _RemoteNotice extends StatelessWidget {
  const _RemoteNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4DD),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ZenColors.gold.withValues(alpha: 0.45)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lock_open_rounded, size: 20, color: ZenColors.warning),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Remote protection pending',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: ZenColors.ink,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'No GitHub admin token is available in this session and the branch has not been pushed. Do not count P1.6 complete until the required checks are visible on GitHub.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: ZenColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CiJobCard extends StatelessWidget {
  const _CiJobCard({
    required this.title,
    required this.detail,
    required this.icon,
  });

  final String title;
  final String detail;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: ZenColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: ZenColors.surfaceWarm,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: ZenColors.brand),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: ZenColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: ZenColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EvidenceList extends StatelessWidget {
  const _EvidenceList();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: ZenColors.line),
      ),
      child: const Column(
        children: [
          _EvidenceRow(text: 'flutter analyze — no issues'),
          _EvidenceRow(text: 'flutter test — 3 tests passed'),
          _EvidenceRow(text: 'release APK built — 42.2 MB'),
          _EvidenceRow(
            text: 'aapt permissions — no android.permission.INTERNET',
          ),
        ],
      ),
    );
  }
}

class _EvidenceRow extends StatelessWidget {
  const _EvidenceRow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.check_circle_rounded,
            size: 17,
            color: ZenColors.success,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.35,
                color: ZenColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RemoteChecklist extends StatelessWidget {
  const _RemoteChecklist();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ZenColors.line),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RemoteItem(
            text: 'Protect main and develop with one required approval.',
          ),
          _RemoteItem(
            text:
                'Require the checks “Analyze and test” and “Release manifest audit”.',
          ),
          _RemoteItem(text: 'Require branches to be up to date before merge.'),
          _RemoteItem(text: 'Disable force pushes and deletions.'),
          _RemoteItem(
            text: 'Open a test PR and confirm both checks pass before merging.',
          ),
        ],
      ),
    );
  }
}

class _RemoteItem extends StatelessWidget {
  const _RemoteItem({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.radio_button_unchecked_rounded,
              size: 17,
              color: ZenColors.warning,
            ),
          ),
          const SizedBox(width: 8),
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

class _ReviewNote extends StatelessWidget {
  const _ReviewNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ZenColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: ZenColors.brand,
          ),
          const SizedBox(width: 10),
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

class _GateBadge extends StatelessWidget {
  const _GateBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm,
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Text(
        'REVIEW GATE',
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
          color: ZenColors.ink,
        ),
      ),
    );
  }
}

class _BuildLine extends StatelessWidget {
  const _BuildLine();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'Review build · $_reviewBranch @ $_reviewCommit',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 11,
            color: ZenColors.muted,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 3),
        const Text(
          'Review line: P1.5 + P1.7 + P1.9 accepted (cc4f519) · D-06/D-08 confirmed · P1.9 schema v2 migration + P1.12 wiki dataset review candidates (pending approval)',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 10.5, color: ZenColors.muted),
        ),
      ],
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

const _cardTitle = TextStyle(
  fontFamily: _serif,
  fontSize: 22,
  fontWeight: FontWeight.w600,
  color: ZenColors.ink,
);

const _display = TextStyle(
  fontSize: 29,
  height: 1.08,
  fontWeight: FontWeight.w600,
  letterSpacing: -0.4,
  color: ZenColors.ink,
);

const _eyebrow = TextStyle(
  fontSize: 10.5,
  fontWeight: FontWeight.w700,
  letterSpacing: 1.6,
  color: ZenColors.brand,
);

const _body = TextStyle(fontSize: 14.5, height: 1.45, color: ZenColors.ink);

const _bodySmall = TextStyle(fontSize: 13, height: 1.4, color: ZenColors.muted);

// ---------------------------------------------------------------------------
// P1.13 visual-system preview. Layout content is synthetic; no exercise data.
// ---------------------------------------------------------------------------

class _EquipmentVisual {
  const _EquipmentVisual({
    required this.label,
    required this.detail,
    required this.icon,
    required this.base,
    required this.soft,
  });

  final String label;
  final String detail;
  final IconData icon;
  final Color base;
  final Color soft;
}

const _equipmentVisuals = <_EquipmentVisual>[
  _EquipmentVisual(
    label: 'Machine',
    detail: 'selectorized · cable · smith',
    icon: Icons.precision_manufacturing_outlined,
    base: ZenColors.equipmentMachine,
    soft: ZenColors.equipmentMachineSoft,
  ),
  _EquipmentVisual(
    label: 'Free weights',
    detail: 'barbell · dumbbell · kettlebell',
    icon: Icons.fitness_center,
    base: ZenColors.equipmentFreeWeights,
    soft: ZenColors.equipmentFreeWeightsSoft,
  ),
  _EquipmentVisual(
    label: 'Weighted calisthenics',
    detail: 'weight vest · dip belt · chains',
    icon: Icons.sports_gymnastics_outlined,
    base: ZenColors.equipmentWeightedCalisthenics,
    soft: ZenColors.equipmentWeightedCalisthenicsSoft,
  ),
  _EquipmentVisual(
    label: 'Bodyweight / calisthenics',
    detail: 'bodyweight · pull-up bar · bench',
    icon: Icons.accessibility_new_rounded,
    base: ZenColors.equipmentBodyweightCalisthenics,
    soft: ZenColors.equipmentBodyweightCalisthenicsSoft,
  ),
  _EquipmentVisual(
    label: 'Bands / suspension',
    detail: 'band · tube · suspension trainer',
    icon: Icons.waves,
    base: ZenColors.equipmentBandsSuspension,
    soft: ZenColors.equipmentBandsSuspensionSoft,
  ),
  _EquipmentVisual(
    label: 'Cardio equipment',
    detail: 'treadmill · bike · rower',
    icon: Icons.directions_run,
    base: ZenColors.equipmentCardioEquipment,
    soft: ZenColors.equipmentCardioEquipmentSoft,
  ),
  _EquipmentVisual(
    label: 'Conditioning / functional',
    detail: 'sled · medicine ball · battle rope',
    icon: Icons.flash_on,
    base: ZenColors.equipmentConditioningFunctional,
    soft: ZenColors.equipmentConditioningFunctionalSoft,
  ),
];

class _ClassVisual {
  const _ClassVisual({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

const _classVisuals = <_ClassVisual>[
  _ClassVisual(label: 'Compound', icon: Icons.hexagon_outlined),
  _ClassVisual(label: 'Isolation', icon: Icons.circle_outlined),
  _ClassVisual(label: 'Cardio', icon: Icons.diamond_outlined),
  _ClassVisual(label: 'Mobility', icon: Icons.square_outlined),
  _ClassVisual(label: 'Balance', icon: Icons.change_history_rounded),
];

class _BodyAreaVisual {
  const _BodyAreaVisual({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

const _bodyAreaVisuals = <_BodyAreaVisual>[
  _BodyAreaVisual(label: 'Upper body', icon: Icons.north_rounded),
  _BodyAreaVisual(label: 'Lower body', icon: Icons.south_rounded),
  _BodyAreaVisual(label: 'Core', icon: Icons.center_focus_strong_outlined),
  _BodyAreaVisual(label: 'Full body', icon: Icons.all_inclusive_rounded),
];

class _BlockVisual {
  const _BlockVisual({
    required this.label,
    required this.icon,
    required this.accent,
  });

  final String label;
  final IconData icon;
  final Color accent;
}

const _blockVisuals = <_BlockVisual>[
  _BlockVisual(
    label: 'Straight sets',
    icon: Icons.format_list_numbered_rounded,
    accent: ZenColors.ink,
  ),
  _BlockVisual(
    label: 'Superset',
    icon: Icons.link_rounded,
    accent: ZenColors.brand,
  ),
  _BlockVisual(
    label: 'Circuit ×N',
    icon: Icons.loop_rounded,
    accent: ZenColors.gold,
  ),
];

class _EvidenceVisual {
  const _EvidenceVisual({
    required this.code,
    required this.label,
    required this.icon,
    required this.base,
    required this.soft,
  });

  final String code;
  final String label;
  final IconData icon;
  final Color base;
  final Color soft;
}

const _evidenceVisuals = <_EvidenceVisual>[
  _EvidenceVisual(
    code: 'E1',
    label: 'Strong',
    icon: Icons.verified_rounded,
    base: ZenColors.evidenceE1,
    soft: ZenColors.evidenceE1Soft,
  ),
  _EvidenceVisual(
    code: 'E2',
    label: 'Moderate',
    icon: Icons.check_circle_outline_rounded,
    base: ZenColors.evidenceE2,
    soft: ZenColors.evidenceE2Soft,
  ),
  _EvidenceVisual(
    code: 'E3',
    label: 'Limited',
    icon: Icons.help_outline_rounded,
    base: ZenColors.evidenceE3,
    soft: ZenColors.evidenceE3Soft,
  ),
  _EvidenceVisual(
    code: 'E4',
    label: 'Insufficient',
    icon: Icons.radio_button_unchecked_rounded,
    base: ZenColors.evidenceE4,
    soft: ZenColors.evidenceE4Soft,
  ),
];

class _VisualSystemPage extends StatelessWidget {
  const _VisualSystemPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('P1.13 visual system')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const Text('P1.13 · EXERCISE VISUAL SYSTEM', style: _eyebrow),
          const SizedBox(height: 6),
          const Text('Color is a cue, never the only cue', style: _display),
          const SizedBox(height: 8),
          const Text(
            'Equipment families use one primary color channel. Class, body area, block format, and evidence grade carry their own labeled shapes or glyphs, so meaning survives grayscale and color-vision differences.',
            style: _body,
          ),
          const SizedBox(height: 14),
          const _ReviewNote(
            text:
                'Synthetic layout preview only. P1.12 owns exercise names, EN/ES content, claims, citations, and review dates; nothing on this page is an exercise claim.',
          ),
          const SizedBox(height: 24),
          const _SectionTitle('Equipment families'),
          const SizedBox(height: 10),
          const _EquipmentPalette(),
          const SizedBox(height: 24),
          const _SectionTitle('Exercise class shapes'),
          const SizedBox(height: 10),
          _VisualPanel(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final visual in _classVisuals)
                  _VisualChip(icon: visual.icon, label: visual.label),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const _SectionTitle('Body areas'),
          const SizedBox(height: 10),
          _VisualPanel(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final visual in _bodyAreaVisuals)
                  _VisualChip(
                    icon: visual.icon,
                    label: visual.label,
                    background: ZenColors.surfaceWarm,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const _SectionTitle('Workout structures'),
          const SizedBox(height: 10),
          _VisualPanel(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final visual in _blockVisuals)
                  _VisualChip(
                    icon: visual.icon,
                    label: visual.label,
                    iconColor: visual.accent,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const _SectionTitle('Claim-level evidence badges'),
          const SizedBox(height: 10),
          _VisualPanel(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final visual in _evidenceVisuals)
                      _EvidenceBadge(grade: visual),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Claim-level only: the code, label, glyph, and citation links travel together. There is no exercise-wide grade or numeric truth score.',
                  style: _bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const _SectionTitle('Wiki card preview'),
          const SizedBox(height: 10),
          const _WikiCardPreview(
            family: _EquipmentVisual(
              label: 'Free weights',
              detail: 'barbell · dumbbell · kettlebell',
              icon: Icons.fitness_center,
              base: ZenColors.equipmentFreeWeights,
              soft: ZenColors.equipmentFreeWeightsSoft,
            ),
          ),
          const SizedBox(height: 24),
          const _SectionTitle('Hotlink treatment'),
          const SizedBox(height: 10),
          const _VisualPanel(
            padding: EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 3,
              runSpacing: 2,
              children: [
                Text('Open the local entry for ', style: _body),
                Text(
                  'deadlift',
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                    color: ZenColors.brandDeep,
                    decoration: TextDecoration.underline,
                    decorationStyle: TextDecorationStyle.dotted,
                    decorationColor: ZenColors.brand,
                    decorationThickness: 1.5,
                  ),
                ),
                Icon(Icons.link_rounded, size: 16, color: ZenColors.brand),
                Text(' in the local wiki.', style: _body),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const _SectionTitle('Accessibility and conflict checks'),
          const SizedBox(height: 10),
          const _VisualPanel(
            padding: EdgeInsets.fromLTRB(14, 12, 14, 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CheckRow(
                  text:
                      'Equipment contrast: ink on soft ≥ 10.07:1; base on soft ≥ 4.50:1; white on base ≥ 5.46:1.',
                ),
                _CheckRow(
                  text:
                      'Evidence contrast: ink on soft ≥ 10.15:1; base on soft ≥ 5.25:1; white on base ≥ 6.37:1.',
                ),
                _CheckRow(
                  text:
                      'No exact overlap with food, avatar, or action/status tokens; semantic lanes stay separate.',
                ),
                _CheckRow(
                  text:
                      'Color-blind simulation can merge some equipment hues, so every family keeps a unique icon and label; hue is never the sole cue.',
                ),
                _CheckRow(
                  text:
                      'Class shapes, body-area icons, block brackets/loops, and evidence glyphs remain distinct in grayscale.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Center(child: _BuildLine()),
        ],
      ),
    );
  }
}

BoxDecoration _visualPanelDecoration() {
  return BoxDecoration(
    color: ZenColors.surface,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: ZenColors.line),
  );
}

class _VisualPanel extends StatelessWidget {
  const _VisualPanel({
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: _visualPanelDecoration(),
      child: child,
    );
  }
}

class _EquipmentPalette extends StatelessWidget {
  const _EquipmentPalette();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _visualPanelDecoration(),
      child: Column(
        children: [
          for (var index = 0; index < _equipmentVisuals.length; index++) ...[
            _EquipmentRow(family: _equipmentVisuals[index]),
            if (index < _equipmentVisuals.length - 1)
              const Divider(height: 1, color: ZenColors.line),
          ],
        ],
      ),
    );
  }
}

class _EquipmentRow extends StatelessWidget {
  const _EquipmentRow({required this.family});

  final _EquipmentVisual family;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: family.soft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: family.base.withValues(alpha: 0.35)),
            ),
            child: Icon(family.icon, color: family.base, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  family.label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: ZenColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  family.detail,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.3,
                    color: ZenColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 10,
            height: 30,
            decoration: BoxDecoration(
              color: family.base,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ],
      ),
    );
  }
}

class _VisualChip extends StatelessWidget {
  const _VisualChip({
    required this.icon,
    required this.label,
    this.background = ZenColors.surface,
    this.iconColor = ZenColors.ink,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: ZenColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: iconColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: ZenColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _EvidenceBadge extends StatelessWidget {
  const _EvidenceBadge({required this.grade});

  final _EvidenceVisual grade;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Evidence grade ${grade.code} ${grade.label}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: grade.soft,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: grade.base.withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(grade.icon, size: 16, color: grade.base),
            const SizedBox(width: 5),
            Text(
              '${grade.code} · ${grade.label}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: ZenColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FamilyBadge extends StatelessWidget {
  const _FamilyBadge({required this.family});

  final _EquipmentVisual family;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: family.soft,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: family.base.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(family.icon, size: 15, color: family.base),
          const SizedBox(width: 5),
          Text(
            family.label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: ZenColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _WikiCardPreview extends StatelessWidget {
  const _WikiCardPreview({required this.family});

  final _EquipmentVisual family;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: _visualPanelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(height: 4, color: family.base),
          Padding(
            padding: const EdgeInsets.fromLTRB(15, 14, 15, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Example exercise', style: _cardTitle),
                const SizedBox(height: 2),
                const Text(
                  'Alias / common name appears here',
                  style: _bodySmall,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _FamilyBadge(family: family),
                    const _VisualChip(
                      icon: Icons.hexagon_outlined,
                      label: 'Compound',
                    ),
                    const _VisualChip(
                      icon: Icons.north_rounded,
                      label: 'Lower body',
                      background: ZenColors.surfaceWarm,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Plain-language EN/ES summary and alias text live here. Class, body areas, equipment variants, review state, and source IDs are structured fields; P1.12 supplies the verified content.',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: ZenColors.ink,
                  ),
                ),
                const SizedBox(height: 12),
                const Divider(height: 1, color: ZenColors.line),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _EvidenceBadge(
                      grade: _EvidenceVisual(
                        code: 'E2',
                        label: 'Moderate',
                        icon: Icons.check_circle_outline_rounded,
                        base: ZenColors.evidenceE2,
                        soft: ZenColors.evidenceE2Soft,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        'A claim row shows its grade code, label, citation links, caveats, and last-reviewed date. No exercise-wide grade.',
                        style: _bodySmall,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.check_circle_outline_rounded,
              size: 16,
              color: ZenColors.brand,
            ),
          ),
          const SizedBox(width: 8),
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
