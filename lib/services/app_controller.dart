import 'package:flutter/material.dart';

import '../models/appointment.dart';
import '../models/blocked_slot.dart';
import '../models/customer.dart';
import '../models/shop_settings.dart';
import '../utils/arabic_date_utils.dart';
import 'backup_service.dart';
import 'scheduling_service.dart';
import 'storage_interface.dart';
import 'timezone_service.dart';

class AppController extends ChangeNotifier {
  final BarberStorage storage;
  late final SchedulingService scheduling;

  bool isLoading = true;
  ShopSettings settings = const ShopSettings();
  List<Customer> customers = [];
  List<Appointment> allAppointments = [];
  List<BlockedSlot> blockedSlots = [];

  AppController(this.storage) {
    scheduling = SchedulingService(storage);
  }

  Future<void> initialize() async {
    isLoading = true;
    notifyListeners();
    await storage.init();
    await reloadAll();
    isLoading = false;
    notifyListeners();
  }

  Future<void> reloadAll() async {
    settings = await storage.getShopSettings();
    customers = await storage.getAllCustomers();
    allAppointments = await storage.getAllAppointments();
    blockedSlots = await storage.getBlockedSlots();
    notifyListeners();
  }

  Customer? customerById(int id) {
    for (final c in customers) {
      if (c.id == id) return c;
    }
    return null;
  }

  Future<Customer?> checkDuplicatePhone(String phone, {int? excludeId}) {
    final normalized = ArabicDateUtils.normalizePhone(phone);
    if (normalized.isEmpty) return Future.value(null);
    return storage.findCustomerByNormalizedPhone(normalized, excludeId: excludeId);
  }

  Future<Customer> saveCustomer({
    int? id,
    required String name,
    required String phone,
    String notes = '',
  }) async {
    final normalized = ArabicDateUtils.normalizePhone(phone);
    if (id == null) {
      final created = await storage.insertCustomer(
        Customer(
          name: name.trim(),
          phone: phone.trim(),
          normalizedPhone: normalized,
          notes: notes.trim(),
          createdAt: TimezoneService.nowIstanbul().toIso8601String(),
        ),
      );
      await reloadAll();
      return created;
    } else {
      final existing = await storage.getCustomerById(id);
      final updated = Customer(
        id: id,
        name: name.trim(),
        phone: phone.trim(),
        normalizedPhone: normalized,
        notes: notes.trim(),
        createdAt: existing?.createdAt ?? TimezoneService.nowIstanbul().toIso8601String(),
      );
      await storage.updateCustomer(updated);
      await reloadAll();
      return updated;
    }
  }

  Future<Appointment> bookAppointment({
    required int customerId,
    required String date,
    required int slotIndex,
    String notes = '',
  }) async {
    final created = await scheduling.bookAppointment(
      customerId: customerId,
      date: date,
      slotIndex: slotIndex,
      notes: notes,
    );
    await reloadAll();
    return created;
  }

  Future<Appointment> rescheduleAppointment({
    required int appointmentId,
    required String newDate,
    required int newSlotIndex,
  }) async {
    final updated = await scheduling.rescheduleAppointment(
      appointmentId: appointmentId,
      newDate: newDate,
      newSlotIndex: newSlotIndex,
    );
    await reloadAll();
    return updated;
  }

  Future<void> updateAppointmentStatus(int appointmentId, AppointmentStatus status) async {
    await scheduling.updateAppointmentStatus(appointmentId, status);
    await reloadAll();
  }

  Future<void> updateWhatsAppStatus(int appointmentId, WhatsAppStatus status) async {
    await scheduling.updateWhatsAppStatus(appointmentId, status);
    await reloadAll();
  }

  Future<void> blockSlot(String date, int slotIndex, {String reason = ''}) async {
    await scheduling.blockSlot(date, slotIndex, reason: reason);
    await reloadAll();
  }

  Future<void> blockFullDay(String date, {String reason = 'إجازة'}) async {
    await scheduling.blockFullDay(date, reason: reason);
    await reloadAll();
  }

  Future<void> unblockSlotOrDay(String date, int slotIndex) async {
    await scheduling.unblockSlotOrDay(date, slotIndex);
    await reloadAll();
  }

  Future<void> saveSettings(ShopSettings updated) async {
    await storage.saveShopSettings(updated);
    await reloadAll();
  }

  Future<String> exportBackupJson() {
    return BackupService.exportToJson(storage);
  }

  Future<void> restoreBackupJson(String json) async {
    await BackupService.importFromJson(storage, json);
    await reloadAll();
  }
}

class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    super.key,
    required AppController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in widget tree');
    return scope!.notifier!;
  }
}
