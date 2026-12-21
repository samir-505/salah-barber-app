import 'package:timezone/timezone.dart' as tz;

import '../models/appointment.dart';
import '../models/blocked_slot.dart';
import '../models/customer.dart';
import '../models/shop_settings.dart';
import 'storage_interface.dart';
import 'timezone_service.dart';

class SlotUnavailableException implements Exception {
  final String message;
  const SlotUnavailableException(this.message);

  @override
  String toString() => message;
}

enum SlotAvailability {
  available,
  booked,
  blocked,
  holiday,
  past,
}

class SlotInfo {
  final int slotIndex;
  final SlotAvailability availability;
  final Appointment? appointment;
  final Customer? customer;
  final String? blockReason;

  const SlotInfo({
    required this.slotIndex,
    required this.availability,
    this.appointment,
    this.customer,
    this.blockReason,
  });
}

class SchedulingService {
  /// ساعات العمل: 10:00 صباحًا حتى 10:00 مساءً (12 ساعة × فترتين = 24 فترة)
  static const int totalSlotsPerDay = 24;
  static const int openHour = 10;
  static const int closeHour = 22;
  static const int slotMinutes = 30;

  final BarberStorage storage;
  final tz.TZDateTime Function() _nowProvider;

  SchedulingService(
    this.storage, {
    tz.TZDateTime Function()? nowProvider,
  }) : _nowProvider = nowProvider ?? TimezoneService.nowIstanbul;

  static List<int> generateAllSlotIndices() {
    return List<int>.generate(totalSlotsPerDay, (i) => i);
  }

  Future<List<SlotInfo>> getDaySlots(String date) async {
    final settings = await storage.getShopSettings();
    final appointments = await storage.getAppointmentsByDate(date);
    final blocked = await storage.getBlockedSlotsForDate(date);
    final customers = await storage.getAllCustomers();
    final customerById = {for (final c in customers) c.id: c};

    final dt = TimezoneService.parseDate(date);
    final isWeeklyHoliday = settings.weeklyHolidays.contains(dt.weekday);
    final fullDayBlock = blocked.where((b) => b.isFullDay).toList();
    final blockedByIndex = {
      for (final b in blocked.where((b) => !b.isFullDay)) b.slotIndex: b,
    };

    final activeAppointmentsByIndex = <int, Appointment>{};
    for (final a in appointments) {
      if (a.status != AppointmentStatus.cancelled) {
        activeAppointmentsByIndex[a.slotIndex] = a;
      }
    }

    final now = _nowProvider();
    final slots = <SlotInfo>[];

    for (final index in generateAllSlotIndices()) {
      final appt = activeAppointmentsByIndex[index];
      if (appt != null) {
        slots.add(
          SlotInfo(
            slotIndex: index,
            availability: SlotAvailability.booked,
            appointment: appt,
            customer: customerById[appt.customerId],
          ),
        );
        continue;
      }

      if (isWeeklyHoliday) {
        slots.add(
          SlotInfo(
            slotIndex: index,
            availability: SlotAvailability.holiday,
            blockReason: 'إجازة أسبوعية',
          ),
        );
        continue;
      }

      if (fullDayBlock.isNotEmpty) {
        slots.add(
          SlotInfo(
            slotIndex: index,
            availability: SlotAvailability.blocked,
            blockReason: fullDayBlock.first.reason.isEmpty
                ? 'اليوم محظور'
                : fullDayBlock.first.reason,
          ),
        );
        continue;
      }

      if (blockedByIndex.containsKey(index)) {
        final reason = blockedByIndex[index]!.reason;
        slots.add(
          SlotInfo(
            slotIndex: index,
            availability: SlotAvailability.blocked,
            blockReason: reason.isEmpty ? 'فترة محظورة' : reason,
          ),
        );
        continue;
      }

      final slotStart = TimezoneService.slotStartTime(date, index);
      if (slotStart.isBefore(now)) {
        slots.add(
          SlotInfo(
            slotIndex: index,
            availability: SlotAvailability.past,
          ),
        );
        continue;
      }

      slots.add(
        SlotInfo(
          slotIndex: index,
          availability: SlotAvailability.available,
        ),
      );
    }

    return slots;
  }

  Future<List<int>> getAvailableSlotIndices(String date) async {
    final daySlots = await getDaySlots(date);
    return daySlots
        .where((s) => s.availability == SlotAvailability.available)
        .map((s) => s.slotIndex)
        .toList();
  }

  Future<bool> isDayHolidayOrFullBlocked(String date) async {
    final settings = await storage.getShopSettings();
    final dt = TimezoneService.parseDate(date);
    if (settings.weeklyHolidays.contains(dt.weekday)) return true;
    final blocked = await storage.getBlockedSlotsForDate(date);
    return blocked.any((b) => b.isFullDay);
  }

  Future<void> _validateSlotForBooking(
    String date,
    int slotIndex, {
    int? ignoreAppointmentId,
  }) async {
    if (slotIndex < 0 || slotIndex >= totalSlotsPerDay) {
      throw const SlotUnavailableException('رقم الفترة غير صالح');
    }

    final slotStart = TimezoneService.slotStartTime(date, slotIndex);
    final now = _nowProvider();
    if (slotStart.isBefore(now)) {
      throw const SlotUnavailableException('لا يمكن حجز وقت مضى');
    }

    final settings = await storage.getShopSettings();
    final dt = TimezoneService.parseDate(date);
    if (settings.weeklyHolidays.contains(dt.weekday)) {
      throw const SlotUnavailableException('هذا اليوم إجازة أسبوعية للمحل');
    }

    final blocked = await storage.getBlockedSlotsForDate(date);
    if (blocked.any((b) => b.isFullDay)) {
      throw const SlotUnavailableException('هذا اليوم محظور بالكامل');
    }
    if (blocked.any((b) => b.slotIndex == slotIndex)) {
      throw const SlotUnavailableException('هذه الفترة محظورة');
    }

    final existing = await storage.getAppointmentsByDate(date);
    final hasConflict = existing.any(
      (a) =>
          a.id != ignoreAppointmentId &&
          a.slotIndex == slotIndex &&
          a.status != AppointmentStatus.cancelled,
    );
    if (hasConflict) {
      throw const SlotUnavailableException('هذه الفترة محجوزة لزبون آخر');
    }
  }

  Future<Appointment> bookAppointment({
    required int customerId,
    required String date,
    required int slotIndex,
    String notes = '',
  }) async {
    await _validateSlotForBooking(date, slotIndex);
    final nowIso = _nowProvider().toIso8601String();
    final appt = Appointment(
      customerId: customerId,
      date: date,
      slotIndex: slotIndex,
      status: AppointmentStatus.upcoming,
      whatsappStatus: WhatsAppStatus.pending,
      notes: notes.trim(),
      createdAt: nowIso,
      updatedAt: nowIso,
    );
    return storage.insertAppointment(appt);
  }

  Future<Appointment> rescheduleAppointment({
    required int appointmentId,
    required String newDate,
    required int newSlotIndex,
  }) async {
    final existing = await storage.getAppointmentById(appointmentId);
    if (existing == null) {
      throw const SlotUnavailableException('الموعد غير موجود');
    }
    await _validateSlotForBooking(
      newDate,
      newSlotIndex,
      ignoreAppointmentId: appointmentId,
    );
    final updated = existing.copyWith(
      date: newDate,
      slotIndex: newSlotIndex,
      status: AppointmentStatus.upcoming,
      updatedAt: _nowProvider().toIso8601String(),
    );
    await storage.updateAppointment(updated);
    return updated;
  }

  Future<Appointment> updateAppointmentStatus(
    int appointmentId,
    AppointmentStatus status,
  ) async {
    final existing = await storage.getAppointmentById(appointmentId);
    if (existing == null) {
      throw const SlotUnavailableException('الموعد غير موجود');
    }
    if (existing.status == AppointmentStatus.cancelled &&
        status != AppointmentStatus.cancelled) {
      await _validateSlotForBooking(
        existing.date,
        existing.slotIndex,
        ignoreAppointmentId: appointmentId,
      );
    }
    final updated = existing.copyWith(
      status: status,
      updatedAt: _nowProvider().toIso8601String(),
    );
    await storage.updateAppointment(updated);
    return updated;
  }

  Future<Appointment> updateWhatsAppStatus(
    int appointmentId,
    WhatsAppStatus status,
  ) async {
    final existing = await storage.getAppointmentById(appointmentId);
    if (existing == null) {
      throw const SlotUnavailableException('الموعد غير موجود');
    }
    final updated = existing.copyWith(
      whatsappStatus: status,
      updatedAt: _nowProvider().toIso8601String(),
    );
    await storage.updateAppointment(updated);
    return updated;
  }

  Future<void> blockSlot(String date, int slotIndex, {String reason = ''}) async {
    final existing = await storage.getAppointmentsByDate(date);
    final hasActive = existing.any(
      (a) => a.slotIndex == slotIndex && a.status != AppointmentStatus.cancelled,
    );
    if (hasActive) {
      throw const SlotUnavailableException(
        'يوجد موعد محجوز في هذه الفترة. ألغِ الموعد أولًا قبل الحظر.',
      );
    }
    await storage.insertBlockedSlot(
      BlockedSlot(date: date, slotIndex: slotIndex, reason: reason.trim()),
    );
  }

  Future<void> blockFullDay(String date, {String reason = 'إجازة'}) async {
    await storage.insertBlockedSlot(
      BlockedSlot(
        date: date,
        slotIndex: BlockedSlot.fullDayIndex,
        reason: reason.trim(),
      ),
    );
  }

  Future<void> unblockSlotOrDay(String date, int slotIndex) async {
    await storage.deleteBlockedByDateAndSlot(date, slotIndex);
  }
}
