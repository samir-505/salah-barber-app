import 'package:flutter_test/flutter_test.dart';
import 'package:salah_barber/models/appointment.dart';
import 'package:salah_barber/models/customer.dart';
import 'package:salah_barber/models/shop_settings.dart';
import 'package:salah_barber/services/scheduling_service.dart';
import 'package:salah_barber/services/storage_interface.dart';
import 'package:salah_barber/services/timezone_service.dart';
import 'package:salah_barber/services/whatsapp_service.dart';
import 'package:salah_barber/utils/arabic_date_utils.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(() {
    TimezoneService.initialize();
  });

  group('اختبارات قواعد المواعيد للحلاق صلاح', () {
    test('عدد الفترات اليومية هو 24 فترة من 10:00 ص حتى 10:00 م', () {
      final indices = SchedulingService.generateAllSlotIndices();
      expect(SchedulingService.totalSlotsPerDay, 24);
      expect(indices.length, 24);

      final firstStart = TimezoneService.slotStartTime('2026-06-15', indices.first);
      expect(firstStart.hour, 10);
      expect(firstStart.minute, 0);

      // آخر موعد (رقم 23) يبدأ الساعة 9:30 مساءً (21:30) وينتهي الساعة 10:00 مساءً (22:00)
      final lastStart = TimezoneService.slotStartTime('2026-06-15', indices.last);
      final lastEnd = TimezoneService.slotEndTime('2026-06-15', indices.last);
      expect(lastStart.hour, 21);
      expect(lastStart.minute, 30);
      expect(lastEnd.hour, 22);
      expect(lastEnd.minute, 0);
      expect(ArabicDateUtils.formatSlotStartArabic(23), '09:30 مساءً');
    });

    test('منع حجز الفترة نفسها لأكثر من زبون وإتاحة الفترة بعد الإلغاء', () async {
      final storage = InMemoryBarberStorage();
      final fixedNow = tz.TZDateTime(TimezoneService.istanbul, 2026, 6, 15, 9, 0);
      final service = SchedulingService(storage, nowProvider: () => fixedNow);

      final c1 = await storage.insertCustomer(
        const Customer(
          name: 'أحمد',
          phone: '+905551111111',
          normalizedPhone: '905551111111',
          createdAt: '2026-06-15T08:00:00',
        ),
      );
      final c2 = await storage.insertCustomer(
        const Customer(
          name: 'محمد',
          phone: '+905552222222',
          normalizedPhone: '905552222222',
          createdAt: '2026-06-15T08:05:00',
        ),
      );

      final appt = await service.bookAppointment(
        customerId: c1.id!,
        date: '2026-06-15',
        slotIndex: 23, // 9:30 مساءً
      );

      await expectLater(
        service.bookAppointment(
          customerId: c2.id!,
          date: '2026-06-15',
          slotIndex: 23,
        ),
        throwsA(isA<SlotUnavailableException>()),
      );

      await service.updateAppointmentStatus(appt.id!, AppointmentStatus.cancelled);

      final newAppt = await service.bookAppointment(
        customerId: c2.id!,
        date: '2026-06-15',
        slotIndex: 23,
      );
      expect(newAppt.customerId, c2.id);
    });

    test('منع حجز وقت مضى أو فترة محظورة أو يوم إجازة', () async {
      final storage = InMemoryBarberStorage();
      // الساعة 11:15 صباحًا بتوقيت إسطنبول
      final fixedNow = tz.TZDateTime(TimezoneService.istanbul, 2026, 6, 15, 11, 15);
      final service = SchedulingService(storage, nowProvider: () => fixedNow);

      final c1 = await storage.insertCustomer(
        const Customer(
          name: 'خالد',
          phone: '+905553333333',
          normalizedPhone: '905553333333',
          createdAt: '2026-06-15T08:00:00',
        ),
      );

      // الفترة 0 (10:00 ص) والفترة 2 (11:00 ص) مضى وقتهما
      await expectLater(
        service.bookAppointment(
          customerId: c1.id!,
          date: '2026-06-15',
          slotIndex: 2,
        ),
        throwsA(isA<SlotUnavailableException>()),
      );

      // حظر الفترة 4 (12:00 م)
      await service.blockSlot('2026-06-15', 4, reason: 'استراحة');
      await expectLater(
        service.bookAppointment(
          customerId: c1.id!,
          date: '2026-06-15',
          slotIndex: 4,
        ),
        throwsA(isA<SlotUnavailableException>()),
      );

      // حظر اليوم التالي بالكامل
      await service.blockFullDay('2026-06-16', reason: 'إجازة');
      final nextDayAvailable = await service.getAvailableSlotIndices('2026-06-16');
      expect(nextDayAvailable, isEmpty);
    });

    test('تنسيق رسالة واتساب وتوحيد رقم الهاتف لاكتشاف التكرار', () {
      expect(
        ArabicDateUtils.normalizePhone('+90 555-123 4567'),
        ArabicDateUtils.normalizePhone('00905551234567'),
      );

      const customer = Customer(
        id: 1,
        name: 'يوسف',
        phone: '+905551234567',
        normalizedPhone: '905551234567',
        createdAt: '',
      );
      const appt = Appointment(
        id: 1,
        customerId: 1,
        date: '2026-06-15',
        slotIndex: 23,
        createdAt: '',
        updatedAt: '',
      );

      final msgNoAddr = WhatsAppService.buildConfirmationMessage(
        customer: customer,
        appointment: appt,
        settings: const ShopSettings(shopAddress: ''),
      );
      expect(msgNoAddr.contains('يوسف'), true);
      expect(msgNoAddr.contains('09:30 مساءً'), true);
      expect(msgNoAddr.contains('📍'), false);
    });
  });
}
