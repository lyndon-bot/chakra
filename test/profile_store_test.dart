import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/review/profile_store.dart';

Map<String, Object?> _syntheticProfile({String title = 'Synthetic preview'}) {
  final synthetic = {
    'meta': {
      'title': title,
      'dated_sessions': 2,
      'entry_count': 3,
      'mapped_exercise_entries': 1,
      'undated_pages': '2-10',
      'body_weight': {'reading_count': 0, 'direction': 'unknown'},
    },
    'top_groups': [
      {'id': 'quadriceps', 'count': 1},
    ],
    'sessions': [
      {
        'date_label': 'Jan 1',
        'focus': 'Synthetic session',
        'entries': [
          {
            'raw': 'Leg press 10 kg 5',
            'name': 'Leg press',
            'kind': 'exercise',
            'groups': ['quadriceps'],
            'tags': [],
            'canonical_id': null,
            'canonical_name': null,
          },
          {
            'raw': 'Super set',
            'name': 'Super set',
            'kind': 'header',
            'groups': [],
            'tags': [],
          },
        ],
      },
    ],
    'undated_entries': [
      {
        'raw': 'Synthetic note',
        'name': '',
        'kind': 'note',
        'groups': [],
        'tags': [],
      },
    ],
  };
  return synthetic;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('local review account hashes a passcode and can be reloaded', () async {
    final directory = await Directory.systemTemp.createTemp(
      'zen-review-account-',
    );
    addTearDown(() => directory.delete(recursive: true));
    final store = ReviewLocalStore(directoryProvider: () async => directory);

    final account = await store.createAccount(
      displayName: 'Reviewer',
      passcode: '2468',
    );
    expect(account.displayName, 'Reviewer');
    expect(await store.verifyPasscode(account, '2468'), isTrue);
    expect(await store.verifyPasscode(account, '0000'), isFalse);

    final rawAccount = await File(
      '${directory.path}/review_account.json',
    ).readAsString();
    expect(rawAccount.contains('2468'), isFalse);

    final reloaded = await store.loadAccount();
    expect(reloaded, isNotNull);
    expect(reloaded!.displayName, 'Reviewer');
    expect(reloaded.passHash, account.passHash);
  });

  test('local review profile parses synthetic session data', () async {
    final directory = await Directory.systemTemp.createTemp(
      'zen-review-profile-',
    );
    addTearDown(() => directory.delete(recursive: true));
    final store = ReviewLocalStore(directoryProvider: () async => directory);
    final synthetic = _syntheticProfile();
    await File(
      '${directory.path}/review_profile.json',
    ).writeAsString(jsonEncode(synthetic));

    final profile = await store.loadProfile();
    expect(profile, isNotNull);
    expect(profile!.meta.datedSessions, 2);
    expect(profile.topGroups.single.id, 'quadriceps');
    expect(profile.sessions.single.entries.first.hasMapping, isTrue);
    expect(profile.sessions.single.mappedCount, 1);
    expect(profile.undatedEntries.single.raw, 'Synthetic note');
  });

  test(
    'local review profile import validates and replaces the local file',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'zen-review-import-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final store = ReviewLocalStore(directoryProvider: () async => directory);
      await File(
        '${directory.path}/review_profile.json',
      ).writeAsString(jsonEncode(_syntheticProfile(title: 'Old title')));

      final imported = await store.importProfileBytes(
        utf8.encode(jsonEncode(_syntheticProfile(title: 'Imported title'))),
      );
      expect(imported.meta.title, 'Imported title');
      final loaded = await store.loadProfile();
      expect(loaded, isNotNull);
      expect(loaded!.meta.title, 'Imported title');
      expect(loaded.sessions, isNotEmpty);
    },
  );

  test(
    'local review profile import rejects bad files without replacing',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'zen-review-import-invalid-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final store = ReviewLocalStore(directoryProvider: () async => directory);
      await File(
        '${directory.path}/review_profile.json',
      ).writeAsString(jsonEncode(_syntheticProfile(title: 'Keep me')));

      await expectLater(
        store.importProfileBytes(utf8.encode('not valid json')),
        throwsFormatException,
      );
      await expectLater(
        store.importProfileBytes(
          utf8.encode(jsonEncode({'sessions': <Object>[]})),
        ),
        throwsFormatException,
      );
      final loaded = await store.loadProfile();
      expect(loaded, isNotNull);
      expect(loaded!.meta.title, 'Keep me');
    },
  );

  test('bundled starter profile loads as a fallback', () async {
    final directory = await Directory.systemTemp.createTemp(
      'zen-review-starter-',
    );
    addTearDown(() => directory.delete(recursive: true));
    final store = ReviewLocalStore(directoryProvider: () async => directory);
    expect(await store.loadProfile(), isNull);

    final starter = await store.loadStarterProfile();
    expect(starter, isNotNull);
    expect(starter!.meta.title, 'Starter workout journal');
    expect(starter.sessions, isNotEmpty);
  });
}
