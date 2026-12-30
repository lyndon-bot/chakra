import 'package:flutter/material.dart';

import 'app/app_screens.dart';
import 'app/zen_monkey_app.dart';
import 'data/app_database.dart';
import 'data/repositories/device_local_day_service.dart';
import 'data/repositories/drift_profile_repository.dart';
import 'data/repositories/drift_usage_event_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final database = AppDatabase.open();
  final localDayService = DeviceLocalDayService();
  final profileRepository = DriftProfileRepository(database, localDayService);
  final usageEventRepository = DriftUsageEventRepository(
    database,
    localDayService,
    allowedScreenIds: AppScreens.allowed,
  );

  runApp(
    ZenMonkeyApp(
      profileRepository: profileRepository,
      usageEventRepository: usageEventRepository,
      profileReset: profileRepository,
      localDayService: localDayService,
      onTimeZoneChanged: (timeZone) => localDayService.timeZone = timeZone,
    ),
  );
}
