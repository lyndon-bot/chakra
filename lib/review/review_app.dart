import 'package:flutter/material.dart';

import '../features/visuals/visual_pass_assets.dart';
import '../theme/zen_tokens.dart';
import 'stage_data.dart';

const _serif = 'serif';

class ZenReviewApp extends StatelessWidget {
  const ZenReviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Zen Monkey — Design Review',
      debugShowCheckedModeBanner: false,
      theme: buildZenTheme(),
      home: const _ReviewHome(),
    );
  }
}

class _ReviewHome extends StatefulWidget {
  const _ReviewHome();

  @override
  State<_ReviewHome> createState() => _ReviewHomeState();
}

class _ReviewHomeState extends State<_ReviewHome> {
  int _tab = 0;
  int _stageIndex = 0;
  late final PageController _pageController;
  late final ScrollController _stageScrollController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _stageScrollController = ScrollController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _stageScrollController.dispose();
    super.dispose();
  }

  void _setStage(int index) {
    if (_stageIndex == index) return;
    setState(() => _stageIndex = index);
  }

  void _openStage(int index) {
    setState(() {
      _stageIndex = index;
      _tab = 0;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_pageController.hasClients) return;
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
      if (_stageScrollController.hasClients) {
        _stageScrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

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
            child: Center(child: _ReviewBadge()),
          ),
        ],
      ),
      body: IndexedStack(
        index: _tab,
        children: [
          _StagesPage(
            controller: _pageController,
            scrollController: _stageScrollController,
            currentIndex: _stageIndex,
            onIndexChanged: _setStage,
          ),
          _JourneyPage(currentStage: _stageIndex, onOpenStage: _openStage),
          const _SystemPage(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) {
          setState(() => _tab = index);
          if (index == 0) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (_stageScrollController.hasClients) {
                _stageScrollController.animateTo(
                  0,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                );
              }
            });
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome),
            label: 'Stages',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Journey',
          ),
          NavigationDestination(
            icon: Icon(Icons.palette_outlined),
            selectedIcon: Icon(Icons.palette),
            label: 'System',
          ),
        ],
      ),
    );
  }
}

class _StagesPage extends StatelessWidget {
  const _StagesPage({
    required this.controller,
    required this.scrollController,
    required this.currentIndex,
    required this.onIndexChanged,
  });

  final PageController controller;
  final ScrollController scrollController;
  final int currentIndex;
  final ValueChanged<int> onIndexChanged;

  void _goTo(int index) {
    if (index < 0 || index >= avatarStages.length) return;
    onIndexChanged(index);
    controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final stage = avatarStages[currentIndex];
    return SingleChildScrollView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('THE FIVEFOLD GARDEN', style: _eyebrow),
          const SizedBox(height: 6),
          const Text('A practice in five blooms', style: _display),
          const SizedBox(height: 12),
          SizedBox(
            height: 472,
            child: PageView.builder(
              controller: controller,
              itemCount: avatarStages.length,
              onPageChanged: onIndexChanged,
              itemBuilder: (context, index) {
                final item = avatarStages[index];
                return Padding(
                  padding: const EdgeInsets.fromLTRB(5, 10, 5, 16),
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: 600 / 760,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(32),
                          boxShadow: [
                            BoxShadow(
                              color: ZenColors.ink.withValues(alpha: 0.22),
                              blurRadius: 28,
                              offset: const Offset(0, 16),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(32),
                          child: AvatarStageArt(
                            stageNumber: item.number,
                            fit: BoxFit.cover,
                            semanticLabel:
                                'Zen Monkey avatar stage ${item.number}: ${item.name}',
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 2),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            child: Column(
              key: ValueKey(stage.number),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('STAGE ${stage.number} OF 5', style: _eyebrow),
                const SizedBox(height: 4),
                Text(stage.name, style: _stageTitle),
                const SizedBox(height: 8),
                Text(stage.description, style: _body),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final cue in stage.cues) _CueChip(label: cue),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              IconButton(
                key: const Key('stage-previous'),
                tooltip: 'Previous stage',
                onPressed: currentIndex > 0
                    ? () => _goTo(currentIndex - 1)
                    : null,
                style: IconButton.styleFrom(
                  backgroundColor: ZenColors.surface,
                  side: const BorderSide(color: ZenColors.line),
                ),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < avatarStages.length; i++)
                      _StageDot(
                        index: i,
                        selected: i == currentIndex,
                        onTap: () => _goTo(i),
                      ),
                  ],
                ),
              ),
              IconButton(
                key: const Key('stage-next'),
                tooltip: 'Next stage',
                onPressed: currentIndex < avatarStages.length - 1
                    ? () => _goTo(currentIndex + 1)
                    : null,
                style: IconButton.styleFrom(
                  backgroundColor: ZenColors.surface,
                  side: const BorderSide(color: ZenColors.line),
                ),
                icon: const Icon(Icons.arrow_forward_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Center(
            child: Text(
              'Swipe the card or use the arrows.',
              style: TextStyle(fontSize: 12, color: ZenColors.muted),
            ),
          ),
          const SizedBox(height: 22),
          const _ReviewNote(
            text:
                'Visual direction only. Stage thresholds and the composite mapping are confirmed P1.9 decisions (see docs/SCORING.md); this build previews the garden metaphor, not the final scoring.',
          ),
        ],
      ),
    );
  }
}

class _JourneyPage extends StatelessWidget {
  const _JourneyPage({required this.currentStage, required this.onOpenStage});

  final int currentStage;
  final ValueChanged<int> onOpenStage;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
      children: [
        const Text('THE PATH', style: _eyebrow),
        const SizedBox(height: 6),
        const Text('Five seasons of practice', style: _display),
        const SizedBox(height: 8),
        const Text(
          'Every stage is a direction, not a score. Follow the garden, the posture, and the light as they change.',
          style: _body,
        ),
        const SizedBox(height: 20),
        for (final stage in avatarStages)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _JourneyCard(
              stage: stage,
              selected: stage.number - 1 == currentStage,
              onTap: () => onOpenStage(stage.number - 1),
            ),
          ),
        const SizedBox(height: 8),
        const _ReviewNote(
          text:
              'The avatar is a companion, not a diagnosis. Missing logs hold the last known visual state; no stage is inferred from a gap.',
        ),
      ],
    );
  }
}

class _JourneyCard extends StatelessWidget {
  const _JourneyCard({
    required this.stage,
    required this.selected,
    required this.onTap,
  });

  final AvatarStage stage;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ZenColors.surface,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: selected ? ZenColors.brand : ZenColors.line,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(
                  width: 86,
                  height: 109,
                  child: AvatarStageArt(
                    stageNumber: stage.number,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('STAGE ${stage.number}', style: _eyebrow),
                    const SizedBox(height: 2),
                    Text(stage.name, style: _cardTitle),
                    const SizedBox(height: 5),
                    Text(stage.tagline, style: _bodySmall),
                    const SizedBox(height: 10),
                    const Row(
                      children: [
                        Text(
                          'View stage',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: ZenColors.brand,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 14,
                          color: ZenColors.brand,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: ZenColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _SystemPage extends StatelessWidget {
  const _SystemPage();

  static const _coreSwatches = <_SwatchData>[
    _SwatchData('Paper', ZenColors.paper, '#F7F3EA'),
    _SwatchData('Surface', ZenColors.surface, '#FFFFFF'),
    _SwatchData('Ink', ZenColors.ink, '#293832'),
    _SwatchData('Brand', ZenColors.brand, '#4E6E5D'),
    _SwatchData('Gold', ZenColors.gold, '#C89B44'),
    _SwatchData('Clay', ZenColors.clay, '#B86E52'),
    _SwatchData('Warm', ZenColors.surfaceWarm, '#EFE3CF'),
    _SwatchData('Line', ZenColors.line, '#D8D2C6'),
  ];

  static const _foodSwatches = <_SwatchData>[
    _SwatchData('Red', ZenColors.foodRed, '#C94E4E'),
    _SwatchData('Orange / yellow', ZenColors.foodOrange, '#D68A3C'),
    _SwatchData('Green', ZenColors.foodGreen, '#5E9A65'),
    _SwatchData('Blue / purple', ZenColors.foodPurple, '#6C63A6'),
    _SwatchData('White / brown', ZenColors.foodBrown, '#A98B6A'),
  ];

  static const _avatarSwatches = <_SwatchData>[
    _SwatchData('Muscle', ZenColors.muscle, '#7F9F8A'),
    _SwatchData('Posture', ZenColors.posture, '#C89B44'),
    _SwatchData('Coat', ZenColors.coat, '#B0835C'),
    _SwatchData('Vitality', ZenColors.vitality, '#5E7898'),
    _SwatchData('Aura', ZenColors.aura, '#D8B45A'),
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
      children: [
        const Text('THE SYSTEM', style: _eyebrow),
        const SizedBox(height: 6),
        const Text('A quiet, legible foundation', style: _display),
        const SizedBox(height: 8),
        const Text(
          'A small palette, a few firm rules, and a reading order that never depends on color alone.',
          style: _body,
        ),
        const SizedBox(height: 22),
        const _SectionTitle('Core palette'),
        const SizedBox(height: 10),
        _SwatchWrap(swatches: _coreSwatches),
        const SizedBox(height: 22),
        const _SectionTitle('Food color lanes'),
        const SizedBox(height: 10),
        _SwatchWrap(swatches: _foodSwatches),
        const SizedBox(height: 22),
        const _SectionTitle('Avatar dimension accents'),
        const SizedBox(height: 10),
        _SwatchWrap(swatches: _avatarSwatches),
        const SizedBox(height: 26),
        const _SectionTitle('Rules of the road'),
        const SizedBox(height: 10),
        const _RuleTile(
          icon: Icons.no_meals_outlined,
          title: 'No calorie math',
          body: 'No calorie counts, burn numbers, or macro prescriptions.',
        ),
        const _RuleTile(
          icon: Icons.show_chart_rounded,
          title: 'Weight, gently',
          body:
              'Body weight is a trend arrow and a range band — never a decimal.',
        ),
        const _RuleTile(
          icon: Icons.hourglass_empty_rounded,
          title: 'Missing data is neutral',
          body: 'A gap reads as “not enough data”, never as failure or zero.',
        ),
        const _RuleTile(
          icon: Icons.medical_services_outlined,
          title: 'No diagnosis',
          body: 'No medical advice, treatment plans, or guaranteed outcomes.',
        ),
        const _RuleTile(
          icon: Icons.contrast_rounded,
          title: 'Colour is never alone',
          body:
              'Every category carries a label plus an icon, shape, or pattern.',
        ),
        const SizedBox(height: 26),
        const _SectionTitle('Insight card · layout sample'),
        const SizedBox(height: 10),
        const _InsightSample(),
        const SizedBox(height: 26),
        const _ReviewNote(
          text:
              'This review build contains no real health data. The exercise wiki palette and labels are part of accepted P1.13; the avatar thresholds are confirmed P1.9 / D-06.',
        ),
        const SizedBox(height: 12),
        const Center(
          child: Text(
            'Design review build · local only · no network',
            style: TextStyle(fontSize: 11, color: ZenColors.muted),
          ),
        ),
      ],
    );
  }
}

class _ReviewBadge extends StatelessWidget {
  const _ReviewBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: ZenColors.surfaceWarm,
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Text(
        'DESIGN REVIEW',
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

class _CueChip extends StatelessWidget {
  const _CueChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: ZenColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.auto_awesome_outlined,
            size: 13,
            color: ZenColors.brand,
          ),
          const SizedBox(width: 6),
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

class _StageDot extends StatelessWidget {
  const _StageDot({
    required this.index,
    required this.selected,
    required this.onTap,
  });

  final int index;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Stage ${index + 1}: ${avatarStages[index].name}',
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: selected ? 24 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: selected ? ZenColors.brand : ZenColors.line,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ),
      ),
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

class _SwatchData {
  const _SwatchData(this.name, this.color, this.hex);

  final String name;
  final Color color;
  final String hex;
}

class _SwatchWrap extends StatelessWidget {
  const _SwatchWrap({required this.swatches});

  final List<_SwatchData> swatches;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 14,
      children: [
        for (final swatch in swatches)
          SizedBox(
            width: 100,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: swatch.color,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: swatch.color.computeLuminance() > 0.75
                          ? ZenColors.line
                          : swatch.color,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  swatch.name,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: ZenColors.ink,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  swatch.hex,
                  style: const TextStyle(
                    fontSize: 10,
                    color: ZenColors.muted,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _RuleTile extends StatelessWidget {
  const _RuleTile({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(18),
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
                  body,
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

class _InsightSample extends StatelessWidget {
  const _InsightSample();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: ZenColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: ZenColors.surfaceWarm,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.bar_chart_rounded,
                  size: 18,
                  color: ZenColors.brand,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Strength volume',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: ZenColors.ink,
                      ),
                    ),
                    Text(
                      '7-day window',
                      style: TextStyle(fontSize: 12, color: ZenColors.muted),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: ZenColors.surfaceWarm,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'SAMPLE',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                    color: ZenColors.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                '12',
                style: TextStyle(
                  fontFamily: _serif,
                  fontSize: 36,
                  height: 1,
                  fontWeight: FontWeight.w600,
                  color: ZenColors.ink,
                ),
              ),
              const SizedBox(width: 6),
              const Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: Text(
                  'sets',
                  style: TextStyle(fontSize: 13, color: ZenColors.muted),
                ),
              ),
              const Spacer(),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Prior 7 days',
                    style: TextStyle(fontSize: 11, color: ZenColors.muted),
                  ),
                  Text(
                    '9 sets',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: ZenColors.ink,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Row(
            children: [
              Icon(
                Icons.check_circle_outline_rounded,
                size: 15,
                color: ZenColors.success,
              ),
              SizedBox(width: 5),
              Text(
                '5 of 7 days logged',
                style: TextStyle(fontSize: 12.5, color: ZenColors.muted),
              ),
            ],
          ),
          const Divider(height: 26, color: ZenColors.line),
          const Text(
            'CONTRIBUTING ACTIONS',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: ZenColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _ActionPill(label: 'Workout · Today'),
              _ActionPill(label: 'Workout · Tue'),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Layout sample only. Final metric copy and action links come from the P1.10 Data Analyst contract.',
            style: TextStyle(
              fontSize: 11,
              height: 1.35,
              color: ZenColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: ZenColors.paper,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: ZenColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.arrow_outward_rounded,
            size: 13,
            color: ZenColors.brand,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: ZenColors.ink,
            ),
          ),
        ],
      ),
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

const _stageTitle = TextStyle(
  fontFamily: _serif,
  fontSize: 32,
  height: 1.05,
  fontWeight: FontWeight.w600,
  letterSpacing: -0.3,
  color: ZenColors.ink,
);

const _cardTitle = TextStyle(
  fontSize: 21,
  fontWeight: FontWeight.w700,
  letterSpacing: -0.2,
  color: ZenColors.ink,
);

const _eyebrow = TextStyle(
  fontSize: 10.5,
  fontWeight: FontWeight.w700,
  letterSpacing: 1.6,
  color: ZenColors.brand,
);

const _body = TextStyle(fontSize: 14.5, height: 1.45, color: ZenColors.ink);

const _bodySmall = TextStyle(
  fontSize: 13,
  height: 1.35,
  color: ZenColors.muted,
);
