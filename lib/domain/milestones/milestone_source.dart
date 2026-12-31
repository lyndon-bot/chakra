/// Read boundary for manual local source facts consumed by P2.6 triggers.
///
/// Implementations must return only explicit manual in-app rows (never
/// imported/starter history) and apply current profile targets at evaluation
/// time. The production implementation lives in the data layer over the
/// existing schema tables; tests can inject deterministic facts.
library;

import 'milestone_domain.dart';

/// Reads the manual source facts for milestone evaluation.
abstract interface class MilestoneSourceReader {
  /// Reads a complete manual fact snapshot.
  Future<MilestoneFacts> readFacts();
}

/// Resolves an approved canonical exercise to its canonical muscle groups.
abstract interface class MilestoneMuscleGroupResolver {
  /// Returns canonical group IDs for [exerciseId] (target and supporting
  /// mappings); unknown exercises return an empty set.
  Future<Set<String>> resolveGroups(String exerciseId);
}
