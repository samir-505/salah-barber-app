import 'package:flutter/material.dart';

import '../models/customer.dart';
import '../services/app_controller.dart';
import '../services/scheduling_service.dart';
import '../services/timezone_service.dart';
import '../theme/app_theme.dart';
import '../utils/arabic_date_utils.dart';
import 'appointment_details_screen.dart';

class BookSlotScreen extends StatefulWidget {
  final Customer customer;
  final int? rescheduleAppointmentId;

  const BookSlotScreen({
    super.key,
    required this.customer,
    this.rescheduleAppointmentId,
  });

  @override
  State<BookSlotScreen> createState() => _BookSlotScreenState();
}

class _BookSlotScreenState extends State<BookSlotScreen> {
  late String _selectedDate;
  late final List<String> _upcomingDates;
  final TextEditingController _notesCtrl = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final today = TimezoneService.todayDateString();
    _selectedDate = today;
    _upcomingDates = List.generate(30, (i) => TimezoneService.addDays(today, i));
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirmBooking(int slotIndex) async {
    final isReschedule = widget.rescheduleAppointmentId != null;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isReschedule ? 'تأكيد تعديل الموعد' : 'تأكيد حجز الموعد'),
        content: Text(
          'الزبون: ${widget.customer.name}\n'
          'التاريخ: ${ArabicDateUtils.formatArabicFullDate(_selectedDate)}\n'
          'الوقت: ${ArabicDateUtils.formatSlotRangeArabic(slotIndex)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() => _saving = true);

    final controller = AppScope.of(context);
    try {
      if (isReschedule) {
        await controller.rescheduleAppointment(
          appointmentId: widget.rescheduleAppointmentId!,
          newDate: _selectedDate,
          newSlotIndex: slotIndex,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تعديل الموعد بنجاح')),
        );
        Navigator.pop(context);
      } else {
        final created = await controller.bookAppointment(
          customerId: widget.customer.id!,
          date: _selectedDate,
          slotIndex: slotIndex,
          notes: _notesCtrl.text,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حجز الموعد وإضافته لسجل الزبون')),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => AppointmentDetailsScreen(appointmentId: created.id!),
          ),
        );
      }
    } on SlotUnavailableException catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final isReschedule = widget.rescheduleAppointmentId != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isReschedule ? 'اختيار وقت جديد للموعد' : 'حجز موعد جديد'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            color: AppColors.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'الزبون: ${widget.customer.name}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.gold,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'تظهر أدناه التواريخ المتاحة والفترات الفارغة فقط بتوقيت تركيا.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 76,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _upcomingDates.length,
              itemBuilder: (_, i) {
                final d = _upcomingDates[i];
                return FutureBuilder<bool>(
                  future: controller.scheduling.isDayHolidayOrFullBlocked(d),
                  builder: (context, snap) {
                    final blocked = snap.data ?? false;
                    if (blocked) return const SizedBox.shrink();
                    final selected = d == _selectedDate;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        selected: selected,
                        selectedColor: AppColors.gold,
                        backgroundColor: AppColors.surface,
                        label: Text(
                          ArabicDateUtils.formatArabicShortDate(d),
                          style: TextStyle(
                            color: selected ? AppColors.background : AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onSelected: (_) => setState(() => _selectedDate = d),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          if (!isReschedule)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                controller: _notesCtrl,
                decoration: const InputDecoration(
                  labelText: 'ملاحظة للموعد (اختياري)',
                  hintText: 'مثال: حلاقة ذقن وشعر',
                ),
              ),
            ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Text(
              'الفترات الفارغة المتاحة:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ),
          Expanded(
            child: _saving
                ? const Center(child: CircularProgressIndicator(color: AppColors.gold))
                : FutureBuilder<List<int>>(
                    future: controller.scheduling.getAvailableSlotIndices(_selectedDate),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting &&
                          !snapshot.hasData) {
                        return const Center(
                          child: CircularProgressIndicator(color: AppColors.gold),
                        );
                      }
                      final emptySlots = snapshot.data ?? [];
                      if (emptySlots.isEmpty) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'لا توجد فترات فارغة متاحة في هذا اليوم.\nيرجى اختيار يوم آخر من الشريط أعلاه.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ),
                        );
                      }
                      return GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 2.5,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                        ),
                        itemCount: emptySlots.length,
                        itemBuilder: (_, i) {
                          final slotIndex = emptySlots[i];
                          return ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.surface,
                              foregroundColor: AppColors.available,
                              side: const BorderSide(color: AppColors.available),
                            ),
                            onPressed: () => _confirmBooking(slotIndex),
                            child: Text(
                              ArabicDateUtils.formatSlotStartArabic(slotIndex),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
