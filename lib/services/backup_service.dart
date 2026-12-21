import 'dart:convert';

import '../models/appointment.dart';
import '../models/blocked_slot.dart';
import '../models/customer.dart';
import '../models/shop_settings.dart';
import 'storage_interface.dart';
import 'timezone_service.dart';

class BackupService {
  static Future<String> exportToJson(BarberStorage storage) async {
    final customers = await storage.getAllCustomers();
    final appointments = await storage.getAllAppointments();
    final blocked = await storage.getBlockedSlots();
    final settings = await storage.getShopSettings();

    final payload = {
      'app': 'salah_barber',
      'version': 1,
      'exported_at': TimezoneService.nowIstanbul().toIso8601String(),
      'settings': settings.toMap(),
      'customers': customers.map((e) => e.toMap()).toList(),
      'appointments': appointments.map((e) => e.toMap()).toList(),
      'blocked_slots': blocked.map((e) => e.toMap()).toList(),
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  static Future<void> importFromJson(
    BarberStorage storage,
    String jsonString,
  ) async {
    final decoded = jsonDecode(jsonString);
    if (decoded is! Map<String, dynamic> || decoded['app'] != 'salah_barber') {
      throw const FormatException('ملف النسخة الاحتياطية غير صالح لهذا التطبيق');
    }

    final settingsMap = decoded['settings'] as Map<String, dynamic>?;
    final settings = settingsMap != null
        ? ShopSettings.fromMap(settingsMap)
        : const ShopSettings();

    final customersRaw = (decoded['customers'] as List<dynamic>? ?? []);
    final appointmentsRaw = (decoded['appointments'] as List<dynamic>? ?? []);
    final blockedRaw = (decoded['blocked_slots'] as List<dynamic>? ?? []);

    final customers = customersRaw
        .map((e) => Customer.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    final appointments = appointmentsRaw
        .map((e) => Appointment.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    final blockedSlots = blockedRaw
        .map((e) => BlockedSlot.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();

    await storage.replaceAllData(
      customers: customers,
      appointments: appointments,
      blockedSlots: blockedSlots,
      settings: settings,
    );
  }
}
