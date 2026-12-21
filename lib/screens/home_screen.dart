import 'package:flutter/material.dart';

import '../models/appointment.dart';
import '../services/app_controller.dart';
import '../services/scheduling_service.dart';
import '../services/timezone_service.dart';
import '../theme/app_theme.dart';
import '../utils/arabic_date_utils.dart';
import '../widgets/status_badge.dart';
import 'appointment_details_screen.dart';
import 'customer_form_screen.dart';
import 'customers_screen.dart';

class HomeScreen extends StatelessWidget {
  final VoidCallback onOpenCalendar;

  const HomeScreen({super.key, required this.onOpenCalendar});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final today = TimezoneService.todayDateString();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.content_cut, color: AppColors.gold, size: 22),
            const SizedBox(width: 8),
            Text(controller.settings.shopName),
          ],
        ),
      ),
      body: FutureBuilder<List<SlotInfo>>(
        future: controller.scheduling.getDaySlots(today),
        builder: (context, snapshot) {
          final slots = snapshot.data ?? [];
          final bookedToday = slots
              .where((s) => s.availability == SlotAvailability.booked)
              .toList();
          final availableCount = slots
              .where((s) => s.availability == SlotAvailability.available)
              .length;
          final upcomingCount = bookedToday
              .where((s) => s.appointment?.status == AppointmentStatus.upcoming)
              .length;

          return RefreshIndicator(
            color: AppColors.gold,
            onRefresh: controller.reloadAll,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _HeaderBanner(
                  today: today,
                  upcomingCount: upcomingCount,
                  availableCount: availableCount,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CustomersScreen(selectForBooking: true),
                            ),
                          );
                        },
                        icon: const Icon(Icons.add_circle_outline),
                        label: const Text('حجز موعد لزبون'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CustomerFormScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.person_add_alt_1),
                        label: const Text('زبون جديد'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'مواعيد اليوم',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    TextButton(
                      onPressed: onOpenCalendar,
                      child: const Text('عرض الجدول كاملًا'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (snapshot.connectionState == ConnectionState.waiting &&
                    slots.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator(color: AppColors.gold)),
                  )
                else if (bookedToday.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.event_available,
                            size: 44,
                            color: AppColors.gold,
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'لا توجد مواعيد محجوزة اليوم حتى الآن',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'الفترات المتاحة المتبقية اليوم: $availableCount فترة',
                            style: const TextStyle(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ...bookedToday.map((slot) {
                    final appt = slot.appointment!;
                    final customer = slot.customer;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AppointmentDetailsScreen(
                                appointmentId: appt.id!,
                              ),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.gold.withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      ArabicDateUtils.formatSlotStartArabic(slot.slotIndex),
                                      style: const TextStyle(
                                        color: AppColors.gold,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          customer?.name ?? 'زبون',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        if (customer != null)
                                          Directionality(
                                            textDirection: TextDirection.ltr,
                                            child: Text(
                                              customer.phone,
                                              style: const TextStyle(
                                                color: AppColors.textSecondary,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.chevron_left, color: AppColors.textSecondary),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  StatusBadge.appointment(appt.status),
                                  StatusBadge.whatsapp(appt.whatsappStatus),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HeaderBanner extends StatelessWidget {
  final String today;
  final int upcomingCount;
  final int availableCount;

  const _HeaderBanner({
    required this.today,
    required this.upcomingCount,
    required this.availableCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF232018), Color(0xFF1B1D21)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.gold.withOpacity(0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            ArabicDateUtils.formatArabicFullDate(today),
            style: const TextStyle(
              color: AppColors.gold,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'ساعات العمل: 10:00 صباحًا — 10:00 مساءً (بتوقيت تركيا)',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _StatBox(
                title: 'مواعيد قادمة اليوم',
                value: '$upcomingCount',
                color: AppColors.gold,
              ),
              const SizedBox(width: 10),
              _StatBox(
                title: 'فترات متاحة الآن',
                value: '$availableCount',
                color: AppColors.available,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String title;
  final String value;
  final Color color;

  const _StatBox({
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.background.withOpacity(0.55),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              title,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
