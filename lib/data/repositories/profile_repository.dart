/// Profile, settings, and personal-target read/write contract.
library;

import 'repository_types.dart';

/// The single local profile and its current personal targets.
///
/// Targets are current values used by logging validation and analytics; there
/// is no target-history table in v1.0. Changing a target re-evaluates current
/// and baseline comparisons together. The profile's `usageEventsOptIn` field
/// is read-only here: [UsageEventRepository] owns consent changes so disabling
/// can purge events atomically.
final class UserProfile {
  /// Creates the current profile snapshot.
  const UserProfile({
    required this.id,
    required this.name,
    required this.weightUnit,
    required this.heightCm,
    required this.sleepTargetMin,
    required this.sleepTargetMax,
    required this.waterTargetCups,
    required this.cupMl,
    required this.timeZone,
    required this.usageEventsOptIn,
    required this.createdAtUtc,
    required this.updatedAtUtc,
  });

  /// Stable local profile row ID.
  final int id;

  /// Display name; never sent to a network.
  final String name;

  /// kg or lb for body-weight trend input; training load stores its own unit.
  final WeightUnit weightUnit;

  /// Optional height in centimetres.
  final int? heightCm;

  /// Optional nightly sleep target minimum, in minutes.
  final int? sleepTargetMin;

  /// Optional nightly sleep target maximum, in minutes.
  final int? sleepTargetMax;

  /// Optional daily water target in cups.
  final int? waterTargetCups;

  /// Millilitres in one cup; positive.
  final int cupMl;

  /// `'local'` (device timezone) or an IANA identifier.
  final String timeZone;

  /// Current local usage-event consent; off by default (D-24).
  final bool usageEventsOptIn;

  /// UTC creation timestamp.
  final DateTime createdAtUtc;

  /// UTC last-update timestamp.
  final DateTime updatedAtUtc;
}

/// Mutable profile/settings fields saved by onboarding and settings.
///
/// Deliberately excludes `usageEventsOptIn`: consent is changed only through
/// [UsageEventRepository]. Saving settings must preserve the existing consent
/// flag rather than resetting it.
final class ProfileSettings {
  /// Creates profile settings to save.
  const ProfileSettings({
    required this.name,
    required this.weightUnit,
    required this.heightCm,
    required this.sleepTargetMin,
    required this.sleepTargetMax,
    required this.waterTargetCups,
    required this.cupMl,
    required this.timeZone,
  });

  /// Display name.
  final String name;

  /// Body-weight unit.
  final WeightUnit weightUnit;

  /// Optional height in centimetres.
  final int? heightCm;

  /// Optional sleep target minimum, in minutes.
  final int? sleepTargetMin;

  /// Optional sleep target maximum, in minutes.
  final int? sleepTargetMax;

  /// Optional daily water target in cups.
  final int? waterTargetCups;

  /// Millilitres in one cup; must be positive.
  final int cupMl;

  /// `'local'` or an IANA timezone identifier.
  final String timeZone;
}

/// Local profile repository (aggregate root: `user_profiles`).
///
/// Validation: sleep targets must be ordered when both are present, water
/// target must be non-negative when present, cup volume must be positive, and
/// the timezone identifier must be non-empty. No network calls exist.
abstract interface class ProfileRepository {
  /// Watches the single profile, or `null` before onboarding creates it.
  Stream<UserProfile?> watchProfile();

  /// Reads the single profile, or `null` before onboarding creates it.
  Future<UserProfile?> readProfile();

  /// Creates or updates the profile/settings/targets, preserving consent.
  ///
  /// A target change invalidates derived analytics/insight caches through the
  /// analytics invalidation hook.
  Future<void> saveProfile(ProfileSettings settings);
}
