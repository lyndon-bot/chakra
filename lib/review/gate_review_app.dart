import 'package:flutter/material.dart';

import '../theme/zen_tokens.dart';
import 'taxonomy_data.dart';

const _reviewBranch = 'review/phase1-ci-wiki';
const _reviewCommit = String.fromEnvironment(
  'REVIEW_COMMIT',
  defaultValue: 'working tree',
);
const _serif = 'serif';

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
  int _tab = 0;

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
          'P1.6 CI preparation and the P1.11 Exercise Science Wiki contract.',
          style: _body,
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
          icon: Icons.science_outlined,
          tone: _StatusTone.normal,
          title: 'P1.6 CI prepared locally',
          detail: 'Workflow, PR template, and branch-protection runbook are ready.',
        ),
        const _StatusCard(
          icon: Icons.menu_book_outlined,
          tone: _StatusTone.normal,
          title: 'P1.11 contract ready for this review',
          detail: 'v1.0 contract plus canonical 63-region/24-group taxonomy.',
        ),
        const _StatusCard(
          icon: Icons.hourglass_empty_rounded,
          tone: _StatusTone.muted,
          title: 'P1.12 dataset not started',
          detail: '897 exercises × EN/ES content and citations; no placeholders.',
        ),
        const SizedBox(height: 24),
        const _SectionTitle('Contract at a glance'),
        const SizedBox(height: 10),
        const _GlanceCard(),
        const SizedBox(height: 24),
        const _SectionTitle('Inspect in this build'),
        const SizedBox(height: 10),
        _InspectCard(
          icon: Icons.description_outlined,
          title: 'Contract',
          detail: 'The P1.11 decisions, class/movement model, evidence rubric, and schema delta.',
          onTap: () => onOpenTab(0),
        ),
        _InspectCard(
          icon: Icons.category_outlined,
          title: 'Taxonomy',
          detail: 'Browse all 63 regions and 24 groups; search includes the 89 retained aliases.',
          onTap: () => onOpenTab(1),
        ),
        _InspectCard(
          icon: Icons.verified_outlined,
          title: 'CI',
          detail: 'P1.6 local checks, the two required jobs, and the remaining remote action.',
          onTap: () => onOpenTab(2),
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
              'This build is the review artifact required by P-017: it is installed and open on the emulator before the approval request. It is local-only and contains no user data.',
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
                  border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                ),
                child: const Text(
                  'muscle-map 1.2.2',
                  style: TextStyle(
                    fontSize: 10,
                    color: Color(0xFFE5E4D4),
                  ),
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
            detail: 'machine · free weights · weighted · bodyweight · bands · cardio · conditioning',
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
              const Icon(Icons.arrow_forward_rounded,
                  size: 18, color: ZenColors.brand),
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
                '137 source exercises have null equipment; P1.12 must resolve them with provenance.',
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
          _NextRow(number: '01', text: 'Approve or revise the P1.11 contract.'),
          _NextRow(
            number: '02',
            text:
                'Apply GitHub branch protection for main and develop; the workflow is ready but remote checks are unverified.',
          ),
          _NextRow(
            number: '03',
            text:
                'After approval: P1.10 analytics contract and P1.13 visual system become the next dependency-ready tasks.',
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

  static final _groupById = {
    for (final group in reviewGroups) group.id: group,
  };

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
      final directMatch = region.id.toLowerCase().contains(query) ||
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
              const SizedBox(height: 14),
              TextField(
                controller: _controller,
                textInputAction: TextInputAction.search,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: 'Search region, group, or alias',
                  hintStyle: const TextStyle(fontSize: 13.5, color: ZenColors.muted),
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
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: ZenColors.line),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: ZenColors.brand, width: 1.4),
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
                  separatorBuilder: (context, index) => const SizedBox(height: 9),
                  itemBuilder: (_, index) => _RegionCard(result: results[index]),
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
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: ZenColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
                  ],
                ),
              ),
              if (region.tissue == 'Tendon')
                const _MiniBadge(label: 'Tendon', tone: _MiniTone.normal),
              if (region.noSourceExercise) ...[
                const SizedBox(width: 5),
                const _MiniBadge(label: 'No source exercise', tone: _MiniTone.warn),
              ],
            ],
          ),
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
                  label: _TaxonomyPageState._groupById[groupId]?.name ?? groupId,
                  primary: groupId == region.primaryGroup,
                ),
            ],
          ),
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
          color: primary ? ZenColors.gold.withValues(alpha: 0.55) : ZenColors.line,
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
            const Icon(Icons.search_off_rounded, size: 36, color: ZenColors.muted),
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
          const Icon(Icons.check_circle_rounded,
              size: 17, color: ZenColors.success),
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
          _RemoteItem(text: 'Protect main and develop with one required approval.'),
          _RemoteItem(
            text:
                'Require the checks “Analyze and test” and “Release manifest audit”.',
          ),
          _RemoteItem(text: 'Require branches to be up to date before merge.'),
          _RemoteItem(text: 'Disable force pushes and deletions.'),
          _RemoteItem(
            text:
                'Open a test PR and confirm both checks pass before merging.',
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
            child: Icon(Icons.radio_button_unchecked_rounded,
                size: 17, color: ZenColors.warning),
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
          const Icon(Icons.info_outline_rounded,
              size: 18, color: ZenColors.brand),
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
          'Pending branches: feature/ci · feature/exercise-wiki-contract',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10.5,
            color: ZenColors.muted,
          ),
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

const _body = TextStyle(
  fontSize: 14.5,
  height: 1.45,
  color: ZenColors.ink,
);

const _bodySmall = TextStyle(
  fontSize: 13,
  height: 1.4,
  color: ZenColors.muted,
);
