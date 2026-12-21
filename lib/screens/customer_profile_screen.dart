import 'package:flutter/material.dart';

import '../models/appointment.dart';
import '../services/app_controller.dart';
import '../services/timezone_service.dart';
import '../theme/app_theme.dart';
import '../utils/arabic_date_utils.dart';
import '../widgets/status_badge.dart';
import 'appointment_details_screen.dart';
import 'book_slot_screen.dart';
import 'customer_form_screen.dart';

class CustomerProfileScreen extends StatelessWidget {
  final int customerId;

  const CustomerProfileScreen({super.key, required this.customerId});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final customer = controller.customerById(customerId);

    if (customer == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('ملف الزبون')),
        body: const Center(child: Text('لم يتم العثور على الزبون')),
      );
    }

    final appointments = controller.allAppointments
        .where((a) => a.customerId == customerId)
        .toList()
      ..sort((a, b) {
        final cmp = b.date.compareTo(a.date);
        return cmp != 0 ? cmp : b.slotIndex.compareTo(a.slotIndex);
      });

    final now = TimezoneService.nowIstanbul();
    final upcoming = appointments.where((a) {
      if (a.status != AppointmentStatus.upcoming) return false;
      return !TimezoneService.slotStartTime(a.date, a.slotIndex).isBefore(now);
    }).toList();

    final pastOrOther = appointments.where((a) => !upcoming.contains(a)).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('ملف الزبون'),
        actions: [
          IconButton(
            tooltip: 'تعديل البيانات',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CustomerFormScreen(existing: customer),
                ),
              );
            },
            icon: const Icon(Icons.edit, color: AppColors.gold),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(
                        radius: 26,
                        backgroundColor: AppColors.surfaceAlt,
                        child: Icon(Icons.person, color: AppColors.gold, size: 28),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              customer.name,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: Text(
                                customer.phone,
                                style: const TextStyle(
                                  color: AppColors.gold,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (customer.notes.isNotEmpty) ...[
                    const Divider(height: 24, color: AppColors.border),
                    Text(
                      'ملاحظات: ${customer.notes}',
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => BookSlotScreen(customer: customer),
                ),
              );
            },
            icon: const Icon(Icons.add_circle_outline),
            label: const Text('حجز موعد جديد'),
          ),
          if (upcoming.isNotEmpty) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AppointmentDetailsScreen(
                      appointmentId: upcoming.last.id!,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.chat),
              label: const Text('مشاركة تأكيد الموعد عبر واتساب'),
            ),
          ],
          const SizedBox(height: 22),
          const Text(
            'المواعيد القادمة',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.gold),
          ),
          const SizedBox(height: 8),
          if (upcoming.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'لا توجد مواعيد قادمة لهذا الزبون',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else
            ...upcoming.map((a) => _AppointmentItemCard(appointment: a)),
          const SizedBox(height: 18),
          const Text(
            'سجل المواعيد السابقة',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (pastOrOther.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'لا توجد مواعيد سابقة مسجلة',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else
            ...pastOrOther.map((a) => _AppointmentItemCard(appointment: a)),
        ],
      ),
    );
  }
}

class _AppointmentItemCard extends StatelessWidget {
  final Appointment appointment;

  const _AppointmentItemCard({required this.appointment});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AppointmentDetailsScreen(appointmentId: appointment.id!),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    ArabicDateUtils.formatArabicFullDate(appointment.date),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    ArabicDateUtils.formatSlotStartArabic(appointment.slotIndex),
                    style: const TextStyle(
                      color: AppColors.gold,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  StatusBadge.appointment(appointment.status),
                  StatusBadge.whatsapp(appointment.whatsappStatus),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
