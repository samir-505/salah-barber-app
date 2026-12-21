import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class TimezoneService {
  static const String turkeyZoneName = 'Europe/Istanbul';
  static bool _initialized = false;
  static tz.Location? _istanbul;

  static void initialize() {
    if (_initialized) return;
    tzdata.initializeTimeZones();
    _istanbul = tz.getLocation(turkeyZoneName);
    _initialized = true;
  }

  static tz.Location get istanbul {
    if (!_initialized || _istanbul == null) {
      initialize();
    }
    return _istanbul!;
  }

  static tz.TZDateTime nowIstanbul() {
    return tz.TZDateTime.now(istanbul);
  }

  static String todayDateString() {
    final now = nowIstanbul();
    return formatYyyyMmDd(now.year, now.month, now.day);
  }

  static String formatYyyyMmDd(int year, int month, int day) {
    final m = month.toString().padLeft(2, '0');
    final d = day.toString().padLeft(2, '0');
    return '$year-$m-$d';
  }

  static tz.TZDateTime parseDate(String yyyyMmDd) {
    final parts = yyyyMmDd.split('-');
    if (parts.length != 3) {
      throw FormatException('صيغة التاريخ غير صحيحة: $yyyyMmDd');
    }
    return tz.TZDateTime(
      istanbul,
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  static tz.TZDateTime slotStartTime(String yyyyMmDd, int slotIndex) {
    final parts = yyyyMmDd.split('-');
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    final day = int.parse(parts[2]);
    final totalMinutes = (10 * 60) + (slotIndex * 30);
    final hour = totalMinutes ~/ 60;
    final minute = totalMinutes % 60;
    return tz.TZDateTime(istanbul, year, month, day, hour, minute);
  }

  static tz.TZDateTime slotEndTime(String yyyyMmDd, int slotIndex) {
    return slotStartTime(yyyyMmDd, slotIndex).add(const Duration(minutes: 30));
  }

  static String addDays(String yyyyMmDd, int days) {
    final dt = parseDate(yyyyMmDd).add(Duration(days: days));
    return formatYyyyMmDd(dt.year, dt.month, dt.day);
  }
}
