/// Public P1.5 repository interface contracts.
///
/// Import this barrel from feature/domain code; never import Drift tables or
/// `QueryExecutor` into feature code. Implementations live in Phase 2 and are
/// wired through Riverpod/providers.
library;

export 'analytics_source_repository.dart';
export 'avatar_state_repository.dart';
export 'body_region_visual_map.dart';
export 'economy_repository.dart';
export 'exercise_library_repository.dart';
export 'exercise_taxonomy_repository.dart';
export 'exercise_types.dart';
export 'exercise_wiki_repository.dart';
export 'goal_repository.dart';
export 'hydration_repository.dart';
export 'local_day.dart';
export 'localization_repository.dart';
export 'meal_repository.dart';
export 'milestone_repository.dart';
export 'profile_repository.dart';
export 'quote_repository.dart';
export 'repository_types.dart';
export 'sleep_repository.dart';
export 'usage_event_repository.dart';
export 'weight_trend_repository.dart';
export 'workout_plan_repository.dart';
export 'workout_session_repository.dart';
export 'workout_types.dart';
