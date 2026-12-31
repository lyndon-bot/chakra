import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'exercise_saves.dart';

/// Final D-07 economy rules. Only workout completions are wired to UI in this
/// review build; the other triggers are recorded for their later features.
class ZenCoinRules {
  const ZenCoinRules._();

  static const int mealWithThreeColors = 5;
  static const int sleepTarget = 10;
  static const int hydrationTarget = 5;
  static const int weeklyFullAttendance = 50;
  static const int blindSpotFreeWeek = 30;
  static const int retroactiveLogCost = 10;
  static const int maxRetroactiveLogsPerWeek = 2;
  static const int weeklyAttendanceDays = 3;
  static const int blindSpotGroupCount = 24;
  static const int philosophyCardMin = 20;
  static const int philosophyCardMax = 50;

  static int workoutReward(ExerciseIntensity intensity) {
    return switch (intensity) {
      ExerciseIntensity.light => 10,
      ExerciseIntensity.steady => 20,
      ExerciseIntensity.hard => 30,
    };
  }
}

class ZenCoinEntry {
  const ZenCoinEntry({
    required this.id,
    required this.kind,
    required this.amount,
    required this.sourceEventId,
    required this.createdAt,
    required this.localDate,
    this.exerciseId,
    this.exerciseName,
    this.effort,
    this.note,
    this.balanceAfter,
  });

  final String id;
  final String kind;
  final int amount;

  /// Idempotency key: one ledger entry per source event (D-07).
  final String sourceEventId;
  final String createdAt;
  final String localDate;
  final String? exerciseId;
  final String? exerciseName;
  final String? effort;
  final String? note;
  final int? balanceAfter;

  ZenCoinEntry withBalanceAfter(int value) {
    return ZenCoinEntry(
      id: id,
      kind: kind,
      amount: amount,
      sourceEventId: sourceEventId,
      createdAt: createdAt,
      localDate: localDate,
      exerciseId: exerciseId,
      exerciseName: exerciseName,
      effort: effort,
      note: note,
      balanceAfter: value,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind,
    'amount': amount,
    'source_event_id': sourceEventId,
    'created_at': createdAt,
    'local_date': localDate,
    'exercise_id': exerciseId,
    'exercise_name': exerciseName,
    'effort': effort,
    'note': note,
    'balance_after': balanceAfter,
  };

  static ZenCoinEntry? fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final kind = json['kind'];
    final amount = json['amount'];
    final sourceEventId = json['source_event_id'];
    final createdAt = json['created_at'];
    final localDate = json['local_date'];
    if (id is! String ||
        id.isEmpty ||
        kind is! String ||
        kind.isEmpty ||
        amount is! int ||
        sourceEventId is! String ||
        sourceEventId.isEmpty ||
        createdAt is! String ||
        localDate is! String) {
      return null;
    }
    return ZenCoinEntry(
      id: id,
      kind: kind,
      amount: amount,
      sourceEventId: sourceEventId,
      createdAt: createdAt,
      localDate: localDate,
      exerciseId: json['exercise_id'] is String
          ? json['exercise_id'] as String
          : null,
      exerciseName: json['exercise_name'] is String
          ? json['exercise_name'] as String
          : null,
      effort: json['effort'] is String ? json['effort'] as String : null,
      note: json['note'] is String ? json['note'] as String : null,
      balanceAfter: json['balance_after'] is int
          ? json['balance_after'] as int
          : null,
    );
  }
}

class ZenWallet {
  const ZenWallet(this.entries);

  final List<ZenCoinEntry> entries;

  int get balance => entries.fold(0, (total, entry) => total + entry.amount);

  int get totalEarned => entries
      .where((entry) => entry.amount > 0)
      .fold(0, (total, entry) => total + entry.amount);

  int get totalSpent => entries
      .where((entry) => entry.amount < 0)
      .fold(0, (total, entry) => total + entry.amount.abs());

  int get completedPracticeCount => entries
      .where((entry) => entry.kind == 'workout' && entry.amount > 0)
      .length;

  List<ZenCoinEntry> get recentEntries =>
      entries.reversed.take(20).toList(growable: false);

  /// Consecutive local days ending today or yesterday with at least one
  /// completed workout. A gap ends the streak.
  int currentWorkoutStreak({DateTime? now}) {
    final dates = <String>{};
    for (final entry in entries) {
      if (entry.kind == 'workout' && entry.amount > 0) {
        dates.add(entry.localDate);
      }
    }
    if (dates.isEmpty) return 0;
    final today = _dateOnlyUtc(now ?? DateTime.now());
    final todayString = _dateString(today);
    final yesterdayString = _dateString(
      today.subtract(const Duration(days: 1)),
    );
    final sorted = dates.toList()..sort((a, b) => b.compareTo(a));
    final latest = sorted.first;
    if (latest != todayString && latest != yesterdayString) return 0;
    var cursor = _parseDateString(latest);
    var streak = 0;
    for (final date in sorted) {
      if (date != _dateString(cursor)) break;
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }
}

class ZenLedgerStore {
  ZenLedgerStore({
    Future<Directory> Function()? directoryProvider,
    DateTime Function()? now,
  }) : _directoryProvider = directoryProvider ?? getApplicationSupportDirectory,
       _now = now ?? DateTime.now;

  final Future<Directory> Function() _directoryProvider;
  final DateTime Function() _now;

  Future<File> _file() async {
    final directory = await _directoryProvider();
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return File('${directory.path}/zen_ledger.json');
  }

  Future<List<ZenCoinEntry>> loadEntries() async {
    try {
      final file = await _file();
      if (!await file.exists()) return const [];
      final decoded = jsonDecode(await file.readAsString());
      final rawEntries = decoded is Map ? decoded['entries'] : decoded;
      if (rawEntries is! List) return const [];
      return rawEntries
          .whereType<Map>()
          .map((item) => ZenCoinEntry.fromJson(Map<String, dynamic>.from(item)))
          .whereType<ZenCoinEntry>()
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  Future<ZenWallet> loadWallet() async {
    return ZenWallet(await loadEntries());
  }

  Future<ZenWallet> recordWorkout({
    required String exerciseId,
    required String exerciseName,
    required ExerciseIntensity intensity,
    DateTime? at,
    String? sourceEventId,
  }) async {
    final timestamp = at ?? _now();
    final micros = timestamp.toUtc().microsecondsSinceEpoch;
    final entry = ZenCoinEntry(
      id: 'zen-$micros',
      kind: 'workout',
      amount: ZenCoinRules.workoutReward(intensity),
      sourceEventId: sourceEventId ?? 'workout:$exerciseId:$micros',
      createdAt: timestamp.toUtc().toIso8601String(),
      localDate: _localDateString(timestamp),
      exerciseId: exerciseId,
      exerciseName: exerciseName,
      effort: intensity.id,
      note: 'Workout completed',
    );
    return append(entry);
  }

  /// Append-only ledger write. [entry.sourceEventId] is the idempotency key;
  /// an existing source event is not rewarded twice. Negative entries are
  /// spends and are rejected if they would make the balance negative.
  Future<ZenWallet> append(ZenCoinEntry entry) async {
    final entries = List<ZenCoinEntry>.from(await loadEntries());
    if (entries.any((item) => item.sourceEventId == entry.sourceEventId)) {
      return ZenWallet(entries);
    }
    final balance = entries.fold(0, (total, item) => total + item.amount);
    final nextBalance = balance + entry.amount;
    if (nextBalance < 0) {
      throw StateError('Insufficient Zen Coins for this spend.');
    }
    entries.add(entry.withBalanceAfter(nextBalance));
    await _write(entries);
    return ZenWallet(entries);
  }

  Future<void> _write(List<ZenCoinEntry> entries) async {
    final target = await _file();
    final temporary = File('${target.path}.tmp');
    await temporary.writeAsString(
      jsonEncode({
        'version': 1,
        'entries': entries.map((entry) => entry.toJson()).toList(),
      }),
      flush: true,
    );
    await temporary.rename(target.path);
  }
}

String _localDateString(DateTime value) {
  final local = value.toLocal();
  return '${local.year.toString().padLeft(4, '0')}-'
      '${local.month.toString().padLeft(2, '0')}-'
      '${local.day.toString().padLeft(2, '0')}';
}

String _dateString(DateTime value) {
  return '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}

DateTime _dateOnlyUtc(DateTime value) {
  final local = value.toLocal();
  return DateTime.utc(local.year, local.month, local.day);
}

DateTime _parseDateString(String value) {
  final parts = value.split('-');
  if (parts.length != 3) return DateTime.utc(1970);
  return DateTime.utc(
    int.tryParse(parts[0]) ?? 1970,
    int.tryParse(parts[1]) ?? 1,
    int.tryParse(parts[2]) ?? 1,
  );
}

String zenKindLabel(String kind) {
  return switch (kind) {
    'workout' => 'Workout',
    'meal_colors' => 'Meal · 3+ colors',
    'sleep_target' => 'Sleep target',
    'hydration_target' => 'Hydration target',
    'weekly_attendance' => 'Weekly full attendance',
    'blind_spot_free_week' => 'Blind-spot-free week',
    'spend' => 'Spend',
    _ => kind,
  };
}
