import 'profile_store.dart';

enum GroupProgressState { noExposure, exposedNoLoad, firstComparable, ready }

class GroupTrainingProgress {
  const GroupTrainingProgress({
    required this.groupId,
    required this.state,
    this.lastExposure,
    this.lastComparable,
    this.previousComparable,
    this.lastLoad,
    this.previousLoad,
    this.deltaPercent,
  });

  final String groupId;
  final GroupProgressState state;
  final DateTime? lastExposure;
  final DateTime? lastComparable;
  final DateTime? previousComparable;
  final double? lastLoad;
  final double? previousLoad;
  final double? deltaPercent;

  bool get hasExposure => lastExposure != null;

  bool get hasComparableHistory =>
      state == GroupProgressState.ready &&
      previousComparable != null &&
      lastComparable != null;
}

class _GroupExposure {
  const _GroupExposure({required this.date, required this.load});

  final DateTime? date;
  final double load;
}

/// Training-load progress by muscle group.
///
/// A group's session load is the sum of `sets × reps × load_kg` over entries
/// that list the group. The latest and previous sessions with a parsed load
/// are compared. This is training progress from the user's journal, not a
/// measurement of muscle size, recovery, or medical status.
Map<String, GroupTrainingProgress> buildGroupTrainingProgress(
  ReviewProfileData profile,
) {
  final sessions = <({int order, ReviewSession session})>[];
  var order = 0;
  for (final session in profile.allSessions) {
    sessions.add((order: order, session: session));
    order++;
  }
  sessions.sort((a, b) {
    final ad = a.session.parsedDate;
    final bd = b.session.parsedDate;
    if (ad != null && bd != null) {
      final compared = ad.compareTo(bd);
      if (compared != 0) return compared;
    } else if (ad == null && bd != null) {
      return -1;
    } else if (ad != null && bd == null) {
      return 1;
    }
    return a.order.compareTo(b.order);
  });

  final exposureDates = <String, DateTime>{};
  final parsed = <String, List<_GroupExposure>>{};
  for (final item in sessions) {
    final session = item.session;
    final date = session.parsedDate;
    final touched = <String>{};
    final sessionLoads = <String, double>{};
    for (final entry in session.entries) {
      if (entry.groups.isEmpty) continue;
      touched.addAll(entry.groups);
      final volume = entry.parsedVolume;
      if (volume == null) continue;
      for (final group in entry.groups) {
        sessionLoads[group] = (sessionLoads[group] ?? 0) + volume;
      }
    }
    if (date != null) {
      for (final group in touched) {
        final previous = exposureDates[group];
        if (previous == null || date.isAfter(previous)) {
          exposureDates[group] = date;
        }
      }
    }
    for (final entry in sessionLoads.entries) {
      if (entry.value <= 0) continue;
      parsed
          .putIfAbsent(entry.key, () => <_GroupExposure>[])
          .add(_GroupExposure(date: date, load: entry.value));
    }
  }

  final result = <String, GroupTrainingProgress>{};
  final groupIds = <String>{...exposureDates.keys, ...parsed.keys};
  for (final groupId in groupIds) {
    final loadSessions = parsed[groupId] ?? const <_GroupExposure>[];
    if (loadSessions.isEmpty) {
      result[groupId] = GroupTrainingProgress(
        groupId: groupId,
        state: exposureDates[groupId] == null
            ? GroupProgressState.noExposure
            : GroupProgressState.exposedNoLoad,
        lastExposure: exposureDates[groupId],
      );
      continue;
    }
    final latest = loadSessions.last;
    final previous = loadSessions.length >= 2
        ? loadSessions[loadSessions.length - 2]
        : null;
    final delta = previous != null && previous.load > 0
        ? (latest.load - previous.load) / previous.load * 100
        : null;
    result[groupId] = GroupTrainingProgress(
      groupId: groupId,
      state: previous == null
          ? GroupProgressState.firstComparable
          : GroupProgressState.ready,
      lastExposure: exposureDates[groupId],
      lastComparable: latest.date,
      previousComparable: previous?.date,
      lastLoad: latest.load,
      previousLoad: previous?.load,
      deltaPercent: delta,
    );
  }
  return result;
}
