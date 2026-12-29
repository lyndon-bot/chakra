# Zen Monkey Wellness Simulator

A local-only Android wellness-habit app built with Flutter. It has no runtime network
dependency and no `INTERNET` permission in the release app.

## Local development

Toolchain: FVM 4.4.1, Flutter 3.41.9 (Dart 3.11.5), OpenJDK 17, Android SDK 36.

```bash
fvm install 3.41.9
fvm use 3.41.9
fvm flutter pub get
fvm flutter analyze
fvm flutter test
fvm flutter run -d emulator-5554
```

Plan, environment, analytics, and agent notes are under `docs/`.

FVM's Workspace SDK setting is `.fvm/flutter_sdk` in `.vscode/settings.json`.

## Design review build

A separate walkthrough entrypoint previews the Fivefold Garden avatar stages, the path across
stages, and the palette/display rules. It is a prototype, not the final app shell.

```bash
fvm flutter run -t lib/main_review.dart -d emulator-5554
fvm flutter build apk --release -t lib/main_review.dart
```

The review build uses local SVG assets in `assets/avatars/` and `flutter_svg`; the release
manifest must still have no `INTERNET` permission (D-34).
