/// Standalone route wrapper for the P2.8 goals module.
///
/// Wraps [GoalsModuleView] in a Scaffold for navigation/testing. The
/// production Home tab embeds [GoalsModuleView] directly without a nested app
/// bar. Local-only; no network calls or review-code imports.
library;

import 'package:flutter/material.dart';

import '../../data/repositories/goal_repository.dart';
import '../../domain/goals/goal_service.dart';
import '../../theme/zen_tokens.dart';
import 'goals_module_view.dart';

/// Standalone goals page.
class GoalsModulePage extends StatelessWidget {
  /// Creates the standalone page.
  const GoalsModulePage({
    super.key,
    required this.goalRepository,
    required this.goalService,
  });

  /// Goals repository.
  final GoalRepository goalRepository;

  /// Goals domain service.
  final GoalService goalService;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.flag_outlined, size: 20, color: ZenColors.brand),
            SizedBox(width: 8),
            Text('Goals', style: TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      ),
      body: SafeArea(
        child: GoalsModuleView(
          goalRepository: goalRepository,
          goalService: goalService,
        ),
      ),
    );
  }
}
