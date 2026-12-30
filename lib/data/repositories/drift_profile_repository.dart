import 'package:drift/drift.dart';

import '../app_database.dart' as db;
import 'local_day.dart';
import 'local_profile_reset.dart';
import 'profile_repository.dart';
import 'repository_types.dart';

/// Drift-backed production implementation of [ProfileRepository] over schema
/// v2's single `user_profiles` row.
///
/// The profile row is created by onboarding and updated by settings. The
/// usage-event consent flag is read-only here: [saveProfile] preserves it and
/// never resets it. All dates returned by the contract are UTC instants.
class DriftProfileRepository implements ProfileRepository, LocalProfileReset {
  /// Creates the repository over [database] and the injected D-07 date service.
  DriftProfileRepository(this._database, this._localDay);

  final db.AppDatabase _database;
  final LocalDayService _localDay;

  @override
  Stream<UserProfile?> watchProfile() {
    final query = _database.select(_database.userProfiles)
      ..orderBy([(table) => OrderingTerm.asc(table.id)])
      ..limit(1);
    return query.watchSingleOrNull().map(
      (row) => row == null ? null : _map(row),
    );
  }

  @override
  Future<UserProfile?> readProfile() async {
    final query = _database.select(_database.userProfiles)
      ..orderBy([(table) => OrderingTerm.asc(table.id)])
      ..limit(1);
    final row = await query.getSingleOrNull();
    return row == null ? null : _map(row);
  }

  @override
  Future<void> saveProfile(ProfileSettings settings) async {
    final name = settings.name.trim();
    final timeZone = settings.timeZone.trim();
    _validate(settings, timeZone: timeZone);

    final now = _localDay.nowUtc();
    await _database.transaction(() async {
      final query = _database.select(_database.userProfiles)
        ..orderBy([(table) => OrderingTerm.asc(table.id)])
        ..limit(1);
      final existing = await query.getSingleOrNull();

      if (existing == null) {
        await _database
            .into(_database.userProfiles)
            .insert(
              db.UserProfilesCompanion.insert(
                name: Value(name),
                weightUnit: Value(settings.weightUnit.name),
                heightCm: Value(settings.heightCm),
                sleepTargetMin: Value(settings.sleepTargetMin),
                sleepTargetMax: Value(settings.sleepTargetMax),
                waterTargetCups: Value(settings.waterTargetCups),
                cupMl: Value(settings.cupMl),
                timeZone: Value(timeZone),
                // Consent starts off. UsageEventRepository is its only writer.
                usageEventsOptIn: const Value(false),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            );
      } else {
        await (_database.update(
          _database.userProfiles,
        )..where((table) => table.id.equals(existing.id))).write(
          db.UserProfilesCompanion(
            name: Value(name),
            weightUnit: Value(settings.weightUnit.name),
            heightCm: Value(settings.heightCm),
            sleepTargetMin: Value(settings.sleepTargetMin),
            sleepTargetMax: Value(settings.sleepTargetMax),
            waterTargetCups: Value(settings.waterTargetCups),
            cupMl: Value(settings.cupMl),
            timeZone: Value(timeZone),
            // usageEventsOptIn and createdAt deliberately omitted to preserve
            // existing consent and profile creation time.
            updatedAt: Value(now),
          ),
        );
      }
    });
  }

  @override
  Future<void> clearProfile() async {
    await _database.delete(_database.userProfiles).go();
  }

  UserProfile _map(db.UserProfile row) {
    return UserProfile(
      id: row.id,
      name: row.name,
      weightUnit: _weightUnit(row.weightUnit),
      heightCm: row.heightCm,
      sleepTargetMin: row.sleepTargetMin,
      sleepTargetMax: row.sleepTargetMax,
      waterTargetCups: row.waterTargetCups,
      cupMl: row.cupMl,
      timeZone: row.timeZone,
      usageEventsOptIn: row.usageEventsOptIn,
      createdAtUtc: row.createdAt.toUtc(),
      updatedAtUtc: row.updatedAt.toUtc(),
    );
  }

  WeightUnit _weightUnit(String value) {
    switch (value) {
      case 'kg':
        return WeightUnit.kg;
      case 'lb':
        return WeightUnit.lb;
      default:
        throw StateError('Unsupported weight unit in local profile: $value');
    }
  }

  void _validate(ProfileSettings settings, {required String timeZone}) {
    if (timeZone.isEmpty) {
      throw const RepositoryInvariantException(
        'time_zone_required',
        'Timezone identifier must not be empty.',
      );
    }
    if (settings.sleepTargetMin != null &&
        settings.sleepTargetMax != null &&
        settings.sleepTargetMin! > settings.sleepTargetMax!) {
      throw const RepositoryInvariantException(
        'sleep_target_order',
        'Sleep target minimum must not exceed the maximum.',
      );
    }
    if (settings.waterTargetCups != null && settings.waterTargetCups! < 0) {
      throw const RepositoryInvariantException(
        'water_target_non_negative',
        'Water target must be zero or more cups.',
      );
    }
    if (settings.cupMl <= 0) {
      throw const RepositoryInvariantException(
        'cup_volume_positive',
        'Cup volume must be positive millilitres.',
      );
    }
  }
}
