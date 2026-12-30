import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/device_local_day_service.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';

void main() {
  test('DeviceLocalDayService projects UTC and reads the injected clock', () {
    final service = DeviceLocalDayService(
      timeZone: 'UTC',
      clock: () => DateTime.utc(2026, 12, 30, 23, 30),
    );

    expect(service.timeZone, 'UTC');
    expect(service.nowUtc(), DateTime.utc(2026, 12, 30, 23, 30));
    expect(
      service.localDateAt(DateTime.utc(2026, 12, 31, 3)),
      LocalDate(2026, 12, 31),
    );

    service.timeZone = 'local';
    expect(service.timeZone, 'local');
    service.timeZone = '   ';
    expect(service.timeZone, 'local');
  });
}
