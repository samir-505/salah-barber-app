import '../services/timezone_service.dart';

class ArabicDateUtils {
  static const List<String> _weekdays = [
    'الإثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  static const List<String> _months = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  static String weekdayName(int weekday) {
    return _weekdays[(weekday - 1).clamp(0, 6)];
  }

  static String formatArabicFullDate(String yyyyMmDd) {
    final dt = TimezoneService.parseDate(yyyyMmDd);
    final dayName = weekdayName(dt.weekday);
    final monthName = _months[dt.month - 1];
    return '$dayName ${dt.day} $monthName ${dt.year}';
  }

  static String formatArabicShortDate(String yyyyMmDd) {
    final dt = TimezoneService.parseDate(yyyyMmDd);
    final dayName = weekdayName(dt.weekday);
    return '$dayName ${dt.day}/${dt.month}';
  }

  static String formatHourMinuteArabic(int hour24, int minute) {
    final period = hour24 < 12 ? 'صباحًا' : 'مساءً';
    final hour12 = hour24 == 0
        ? 12
        : hour24 > 12
            ? hour24 - 12
            : hour24;
    final hStr = hour12.toString().padLeft(2, '0');
    final mStr = minute.toString().padLeft(2, '0');
    return '$hStr:$mStr $period';
  }

  static String formatSlotStartArabic(int slotIndex) {
    final totalMinutes = (10 * 60) + (slotIndex * 30);
    return formatHourMinuteArabic(totalMinutes ~/ 60, totalMinutes % 60);
  }

  static String formatSlotRangeArabic(int slotIndex) {
    final startMin = (10 * 60) + (slotIndex * 30);
    final endMin = startMin + 30;
    final startStr = formatHourMinuteArabic(startMin ~/ 60, startMin % 60);
    final endStr = formatHourMinuteArabic(endMin ~/ 60, endMin % 60);
    return '$startStr — $endStr';
  }

  /// توحيد رقم الهاتف لمنع التكرار (أرقام فقط بعد إزالة + و 00 والمسافات)
  static String normalizePhone(String input) {
    var digits = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('00')) {
      digits = digits.substring(2);
    }
    return digits;
  }

  /// صيغة دولية نظيفة لروابط wa.me
  static String formatPhoneForWaMe(String input) {
    return normalizePhone(input);
  }
}
