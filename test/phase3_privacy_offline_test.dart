import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'support/test_database.dart';

/// Phase 3 privacy/offline guard checks (P3.4/P3.5).
///
/// These tests are deliberately static or schema-only: they never read a
/// private owner file, never start the emulator, and never use the network.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(configureTestSqlite);

  test('D-24 usage_events stores only minimal context columns', () async {
    final database = memoryDatabase();
    addTearDown(database.close);
    final columns = database.usageEvents.$columns
        .map((column) => column.name)
        .toList();
    expect(columns, [
      'id',
      'event_type',
      'screen_id',
      'occurred_at',
      'local_date',
      'created_at',
    ]);
    for (final forbidden in [
      'note',
      'notes',
      'content',
      'input',
      'text',
      'title',
      'body',
      'email',
      'device',
      'url',
    ]) {
      expect(columns.contains(forbidden), isFalse, reason: forbidden);
    }
  });

  test('production release inputs contain no network dependency or API', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final dependencyNames = RegExp(
      r'^  ([a-zA-Z0-9_]+):',
      multiLine: true,
    ).allMatches(pubspec).map((match) => match.group(1)!).toSet();
    for (final forbidden in const [
      'http',
      'dio',
      'web_socket_channel',
      'firebase_core',
      'firebase_analytics',
      'connectivity_plus',
      'sentry_flutter',
    ]) {
      expect(
        dependencyNames.contains(forbidden),
        isFalse,
        reason: 'forbidden network dependency $forbidden',
      );
    }

    final mainManifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(
      mainManifest.contains('android.permission.INTERNET'),
      isFalse,
      reason: 'production manifest must not request INTERNET',
    );
    // Debug/profile overlays retain Flutter's development-only permission.
    for (final variant in const ['debug', 'profile']) {
      final manifest = File(
        'android/app/src/$variant/AndroidManifest.xml',
      ).readAsStringSync();
      expect(
        manifest.contains('android.permission.INTERNET'),
        isTrue,
        reason: '$variant manifest documents the review/debug overlay',
      );
    }

    final forbiddenApis = RegExp(
      r'(\bHttpClient\b|\bHttpServer\b|\bRawSocket\b|\bSocket\.connect\b|'
      r'\bWebSocket\b|\bInternetAddress\b|\bNetworkInterface\b|'
      r'\bRawDatagramSocket\b|\bHttpOverrides\b|package:http/|package:dio/|'
      r'web_socket_channel|dart:html|dart:js)',
    );
    final productionDartFiles = _productionDartFiles();
    for (final file in productionDartFiles) {
      expect(
        forbiddenApis.hasMatch(file.readAsStringSync()),
        isFalse,
        reason: 'network API in ${file.path}',
      );
    }

    // D-56 allows only one narrow external-link hand-off: the exercise video
    // card may hand an https YouTube URL to the user's browser/YouTube app.
    // The app itself must not use url_launcher for any other flow, and each
    // launch must remain an external application launch (no in-app web view).
    final launcherFiles = productionDartFiles
        .where(
          (file) => file.readAsStringSync().contains('package:url_launcher/'),
        )
        .map((file) => file.path.replaceAll('\\', '/'))
        .toList();
    expect(launcherFiles, [
      'lib/features/workout/widgets/exercise_video_card.dart',
    ], reason: 'only exercise video hand-off may use url_launcher');
    for (final path in launcherFiles) {
      final source = File(path).readAsStringSync();
      expect(
        source,
        contains('LaunchMode.externalApplication'),
        reason: 'video hand-off must leave the app',
      );
    }
    expect(
      File(
        'lib/data/repositories/exercise_video_links.dart',
      ).readAsStringSync(),
      contains('www.youtube.com'),
      reason: 'link resolver is limited to YouTube',
    );

    // The owner-approved WhatsApp/image sharing path is the only place allowed
    // to import share_plus. It may hand a locally rendered png and caption to
    // Android's share sheet; it must not add a network or in-app web path.
    final shareFiles = productionDartFiles
        .where(
          (file) => file.readAsStringSync().contains('package:share_plus/'),
        )
        .map((file) => file.path.replaceAll('\\', '/'))
        .toList();
    expect(shareFiles, [
      'lib/features/workout/workout_share.dart',
    ], reason: 'only the local workout share bridge may use share_plus');
    for (final path in shareFiles) {
      final source = File(path).readAsStringSync();
      expect(
        source,
        contains("mimeType: 'image/png'"),
        reason: 'workout sharing must hand off a locally generated png',
      );
      expect(
        source,
        contains('SharePlus.instance.share'),
        reason: 'workout sharing uses the system share sheet',
      );
    }

    final ioImporters = productionDartFiles
        .where((file) => file.readAsStringSync().contains("import 'dart:io';"))
        .map((file) => file.path.replaceAll('\\', '/'))
        .toList();
    expect(ioImporters, [
      'lib/data/app_database.dart',
    ], reason: 'dart:io is limited to the local SQLite database path');
  });

  test('private owner data stays out of assets and production code paths', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec.contains('private/'), isFalse);
    expect(File('.gitignore').readAsStringSync(), contains('/private/'));

    for (final file in _productionDartFiles()) {
      final source = file.readAsStringSync();
      expect(
        source.contains('review_profile.json'),
        isFalse,
        reason: 'private owner filename in ${file.path}',
      );
      expect(
        source.contains('private/profile'),
        isFalse,
        reason: 'private owner path in ${file.path}',
      );
    }

    final ownerImportFiles = Directory('lib/domain/owner_import')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));
    expect(ownerImportFiles, isNotEmpty);
    for (final file in ownerImportFiles) {
      final source = file.readAsStringSync();
      expect(
        source.contains("import 'dart:io';"),
        isFalse,
        reason: 'owner import domain must not read files directly',
      );
      expect(
        source.contains('package:file_selector/'),
        isFalse,
        reason: 'file picking stays in the UI layer',
      );
      expect(
        source.contains('package:http/'),
        isFalse,
        reason: 'owner import is offline',
      );
    }
  });
}

Iterable<File> _productionDartFiles() {
  return Directory('lib').listSync(recursive: true).whereType<File>().where((
    file,
  ) {
    final path = file.path.replaceAll('\\', '/');
    return path.endsWith('.dart') && !path.startsWith('lib/review/');
  });
}
