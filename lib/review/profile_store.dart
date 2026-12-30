import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';

/// A local-only review account. There is no server or sync.
class ReviewLocalAccount {
  const ReviewLocalAccount({
    required this.displayName,
    required this.saltBase64,
    required this.passHash,
    required this.createdAt,
  });

  final String displayName;
  final String saltBase64;
  final String passHash;
  final String createdAt;

  Map<String, dynamic> toJson() => {
    'displayName': displayName,
    'saltBase64': saltBase64,
    'passHash': passHash,
    'createdAt': createdAt,
  };

  static ReviewLocalAccount? fromJson(Map<String, dynamic> json) {
    final name = json['displayName'];
    final salt = json['saltBase64'];
    final hash = json['passHash'];
    final created = json['createdAt'];
    if (name is! String ||
        salt is! String ||
        hash is! String ||
        created is! String) {
      return null;
    }
    return ReviewLocalAccount(
      displayName: name,
      saltBase64: salt,
      passHash: hash,
      createdAt: created,
    );
  }
}

class ReviewProfileMeta {
  const ReviewProfileMeta({
    required this.title,
    required this.sourceNote,
    required this.datedSessions,
    required this.datedSessionNote,
    required this.yearRecorded,
    required this.undatedPages,
    required this.undatedEntries,
    required this.bodyWeightReadingCount,
    required this.bodyWeightDirection,
    required this.entryCount,
    required this.mappedExerciseEntries,
    required this.groupCount,
    required this.privacyNote,
    required this.attribution,
    required this.yearInferred,
    required this.inferredYear,
    required this.yearNote,
    required this.inferredEarlyDateRange,
    required this.inferredEarlyNote,
    required this.inferredEarlyConfidence,
    required this.trainingProgressNote,
  });

  final String title;
  final String sourceNote;
  final int datedSessions;
  final String datedSessionNote;
  final bool yearRecorded;
  final String undatedPages;
  final int undatedEntries;
  final int bodyWeightReadingCount;
  final String bodyWeightDirection;
  final int entryCount;
  final int mappedExerciseEntries;
  final int groupCount;
  final String privacyNote;
  final String attribution;
  final bool yearInferred;
  final int? inferredYear;
  final String yearNote;
  final String inferredEarlyDateRange;
  final String inferredEarlyNote;
  final String inferredEarlyConfidence;
  final String trainingProgressNote;

  static ReviewProfileMeta fromJson(Map<String, dynamic> json) {
    final weight = json['body_weight'] is Map
        ? Map<String, dynamic>.from(json['body_weight'] as Map)
        : const <String, dynamic>{};
    return ReviewProfileMeta(
      title: _str(json['title'], 'Local workout journal preview'),
      sourceNote: _str(json['source_note'], ''),
      datedSessions: _int(json['dated_sessions']),
      datedSessionNote: _str(json['dated_session_note'], ''),
      yearRecorded: json['year_recorded'] == true,
      undatedPages: _str(json['undated_pages'], '—'),
      undatedEntries: _int(json['undated_entries']),
      bodyWeightReadingCount: _int(weight['reading_count']),
      bodyWeightDirection: _str(weight['direction'], 'unknown'),
      entryCount: _int(json['entry_count']),
      mappedExerciseEntries: _int(json['mapped_exercise_entries']),
      groupCount: _int(json['groups']),
      privacyNote: _str(json['privacy'], ''),
      attribution: _str(json['attribution'], ''),
      yearInferred: json['year_inferred'] == true,
      inferredYear: _intOrNull(json['inferred_year']),
      yearNote: _str(json['year_note'], ''),
      inferredEarlyDateRange: _str(json['inferred_early_date_range'], ''),
      inferredEarlyNote: _str(json['inferred_early_note'], ''),
      inferredEarlyConfidence: _str(json['inferred_early_confidence'], ''),
      trainingProgressNote: _str(
        (json['training_progress'] is Map
            ? json['training_progress'] as Map
            : const <String, dynamic>{})['note'],
        '',
      ),
    );
  }
}

class ReviewEntry {
  const ReviewEntry({
    required this.raw,
    required this.name,
    required this.kind,
    required this.groups,
    required this.tags,
    required this.canonicalId,
    required this.canonicalName,
    required this.sets,
    required this.reps,
    required this.loadKg,
  });

  final String raw;
  final String name;
  final String kind;
  final List<String> groups;
  final List<String> tags;
  final String? canonicalId;
  final String? canonicalName;
  final int? sets;
  final int? reps;
  final double? loadKg;

  bool get hasMapping => groups.isNotEmpty;

  double? get parsedVolume {
    final s = sets;
    final r = reps;
    final l = loadKg;
    if (s == null || r == null || l == null || s <= 0 || r <= 0 || l <= 0) {
      return null;
    }
    return s * r * l;
  }

  static ReviewEntry fromJson(Map<String, dynamic> json) {
    return ReviewEntry(
      raw: _str(json['raw'], ''),
      name: _str(json['name'], ''),
      kind: _str(json['kind'], 'note'),
      groups: _stringList(json['groups']),
      tags: _stringList(json['tags']),
      canonicalId: json['canonical_id'] is String
          ? json['canonical_id'] as String
          : null,
      canonicalName: json['canonical_name'] is String
          ? json['canonical_name'] as String
          : null,
      sets: _intOrNull(json['sets']),
      reps: _intOrNull(json['reps']),
      loadKg: json['load_kg'] is num
          ? (json['load_kg'] as num).toDouble()
          : null,
    );
  }
}

class ReviewSession {
  const ReviewSession({
    required this.dateLabel,
    required this.focus,
    required this.entries,
    this.dateIso,
    this.inferredDate = false,
    this.dateConfidence,
  });

  final String dateLabel;
  final String focus;
  final List<ReviewEntry> entries;
  final String? dateIso;
  final bool inferredDate;
  final String? dateConfidence;

  int get mappedCount => entries.where((entry) => entry.hasMapping).length;

  DateTime? get parsedDate =>
      dateIso == null ? null : DateTime.tryParse(dateIso!);

  static ReviewSession fromJson(Map<String, dynamic> json) {
    final rawEntries = json['entries'];
    return ReviewSession(
      dateLabel: _str(json['date_label'], '—'),
      focus: _str(json['focus'], ''),
      dateIso: json['date_iso'] is String ? json['date_iso'] as String : null,
      inferredDate: json['inferred_date'] == true,
      dateConfidence: json['date_confidence'] is String
          ? json['date_confidence'] as String
          : null,
      entries: rawEntries is List
          ? rawEntries
                .whereType<Map>()
                .map(
                  (entry) =>
                      ReviewEntry.fromJson(Map<String, dynamic>.from(entry)),
                )
                .toList(growable: false)
          : const [],
    );
  }
}

class ReviewTopGroup {
  const ReviewTopGroup({required this.id, required this.count});

  final String id;
  final int count;
}

class ReviewProfileData {
  const ReviewProfileData({
    required this.meta,
    required this.topGroups,
    required this.sessions,
    required this.undatedEntries,
    required this.inferredSessions,
  });

  final ReviewProfileMeta meta;
  final List<ReviewTopGroup> topGroups;
  final List<ReviewSession> sessions;
  final List<ReviewEntry> undatedEntries;
  final List<ReviewSession> inferredSessions;

  Iterable<ReviewSession> get allSessions sync* {
    yield* inferredSessions;
    yield* sessions;
  }

  static ReviewProfileData fromJson(Map<String, dynamic> json) {
    final rawSessions = json['sessions'];
    final rawGroups = json['top_groups'];
    final rawUndated = json['undated_entries'];
    final rawInferred = json['inferred_sessions'];
    return ReviewProfileData(
      meta: ReviewProfileMeta.fromJson(
        json['meta'] is Map
            ? Map<String, dynamic>.from(json['meta'] as Map)
            : const <String, dynamic>{},
      ),
      topGroups: rawGroups is List
          ? rawGroups
                .whereType<Map>()
                .map((group) {
                  final map = Map<String, dynamic>.from(group);
                  return ReviewTopGroup(
                    id: _str(map['id'], ''),
                    count: _int(map['count']),
                  );
                })
                .where((group) => group.id.isNotEmpty)
                .toList(growable: false)
          : const [],
      sessions: rawSessions is List
          ? rawSessions
                .whereType<Map>()
                .map(
                  (session) => ReviewSession.fromJson(
                    Map<String, dynamic>.from(session),
                  ),
                )
                .toList(growable: false)
          : const [],
      undatedEntries: rawUndated is List
          ? rawUndated
                .whereType<Map>()
                .map(
                  (entry) =>
                      ReviewEntry.fromJson(Map<String, dynamic>.from(entry)),
                )
                .toList(growable: false)
          : const [],
      inferredSessions: rawInferred is List
          ? rawInferred
                .whereType<Map>()
                .map(
                  (session) => ReviewSession.fromJson(
                    Map<String, dynamic>.from(session),
                  ),
                )
                .toList(growable: false)
          : const [],
    );
  }
}

/// File-backed local review account/profile store.
///
/// - account file: `review_account.json` in app support storage.
/// - profile file: `review_profile.json` in app support storage.
/// - starter profile: `assets/data/starter_profile.json`, the approved public
///   starter fallback when no private imported profile exists on-device.
class ReviewLocalStore {
  ReviewLocalStore({Future<Directory> Function()? directoryProvider})
    : _directoryProvider = directoryProvider ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _directoryProvider;

  Future<Directory> _directory() async {
    final directory = await _directoryProvider();
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  Future<File> _accountFile() async {
    final directory = await _directory();
    return File('${directory.path}/review_account.json');
  }

  Future<File> _profileFile() async {
    final directory = await _directory();
    return File('${directory.path}/review_profile.json');
  }

  Future<ReviewLocalAccount?> loadAccount() async {
    try {
      final file = await _accountFile();
      if (!await file.exists()) return null;
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map) return null;
      return ReviewLocalAccount.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return null;
    }
  }

  Future<ReviewLocalAccount> createAccount({
    required String displayName,
    required String passcode,
  }) async {
    final salt = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    final saltBase64 = base64Encode(salt);
    final hash = _hashPasscode(passcode, saltBase64);
    final account = ReviewLocalAccount(
      displayName: displayName.trim(),
      saltBase64: saltBase64,
      passHash: hash,
      createdAt: DateTime.now().toUtc().toIso8601String(),
    );
    final file = await _accountFile();
    await file.writeAsString(jsonEncode(account.toJson()), flush: true);
    return account;
  }

  Future<bool> verifyPasscode(
    ReviewLocalAccount account,
    String passcode,
  ) async {
    final expected = _hashPasscode(passcode, account.saltBase64);
    return _constantTimeEquals(expected, account.passHash);
  }

  Future<void> deleteAccount() async {
    final file = await _accountFile();
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<ReviewProfileData?> loadProfile() async {
    try {
      final file = await _profileFile();
      if (!await file.exists()) return null;
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map) return null;
      return ReviewProfileData.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return null;
    }
  }

  /// Imports a user-selected local profile JSON after validating it.
  ///
  /// The file stays on this device. Nothing is uploaded or loaded from a
  /// network. If validation fails, the previous imported profile is untouched.
  Future<ReviewProfileData> importProfileBytes(List<int> bytes) async {
    const maxBytes = 15 * 1024 * 1024;
    if (bytes.length > maxBytes) {
      throw const FormatException('Profile file is too large.');
    }
    var content = utf8.decode(bytes);
    if (content.startsWith('\uFEFF')) {
      content = content.substring(1);
    }
    final decoded = jsonDecode(content);
    if (decoded is! Map) {
      throw const FormatException('Profile file must contain a JSON object.');
    }
    final profile = ReviewProfileData.fromJson(
      Map<String, dynamic>.from(decoded),
    );
    if (profile.sessions.isEmpty && profile.undatedEntries.isEmpty) {
      throw const FormatException(
        'Profile file has no review sessions or entries.',
      );
    }
    final target = await _profileFile();
    final temporary = File('${target.path}.import.tmp');
    await temporary.writeAsString(content, flush: true);
    await temporary.rename(target.path);
    return profile;
  }

  /// Loads the approved public starter profile bundled with the app.
  ///
  /// This is a fallback only: an imported on-device profile always takes
  /// precedence. The starter is read from the asset bundle without writing it
  /// into the private app-support file.
  Future<ReviewProfileData?> loadStarterProfile() async {
    try {
      final content = await rootBundle.loadString(
        'assets/data/starter_profile.json',
      );
      final decoded = jsonDecode(content);
      if (decoded is! Map) return null;
      return ReviewProfileData.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return null;
    }
  }

  Future<bool> hasProfileFile() async {
    try {
      return await (await _profileFile()).exists();
    } catch (_) {
      return false;
    }
  }

  static String _hashPasscode(String passcode, String saltBase64) {
    final salt = base64Decode(saltBase64);
    final digest = sha256.convert(<int>[...salt, ...utf8.encode(passcode)]);
    return digest.toString();
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var result = 0;
    for (var i = 0; i < a.length; i++) {
      result |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return result == 0;
  }
}

String _str(Object? value, String fallback) {
  return value is String ? value : fallback;
}

int _int(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return 0;
}

int? _intOrNull(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return null;
}

List<String> _stringList(Object? value) {
  if (value is! List) return const [];
  return value.whereType<String>().toList(growable: false);
}
