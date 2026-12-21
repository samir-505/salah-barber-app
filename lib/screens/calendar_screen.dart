import 'package:flutter/material.dart';

import '../models/blocked_slot.dart';
import '../models/customer.dart';
import '../services/app_controller.dart';
import '../services/scheduling_service.dart';
import '../services/timezone_service.dart';
import '../theme/app_theme.dart';
import '../utils/arabic_date_utils.dart';
import '../widgets/status_badge.dart';
import 'appointment_details_screen.dart';
import 'customer_form_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late String _selectedDate;
  bool _isWeeklyView = false;

  @override
  void initState() {
    super.initState();
    _selectedDate = TimezoneService.todayDateString();
  }

  Future<void> _pickDate() async {
    final current = TimezoneService.parseDate(_selectedDate);
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(current.year, current.month, current.day),
      firstDate: DateTime(2024, 1, 1),
      lastDate: DateTime(2030, 12, 31),
    );
    if (picked != null) {
      setState(() {
        _selectedDate =
            TimezoneService.formatYyyyMmDd(picked.year, picked.month, picked.day);
      });
    }
  }

  Future<void> _toggleFullDayBlock(AppController controller, bool isBlocked) async {
    if (isBlocked) {
      await controller.unblockSlotOrDay(_selectedDate, BlockedSlot.fullDayIndex);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إلغاء حظر اليوم')),
        );
      }
      return;
    }

    final reasonCtrl = TextEditingController(text: 'إجازة');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حظر اليوم كاملًا / تسجيل إجازة'),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(labelText: 'سبب الإجازة أو الحظر'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('تراجع'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حظر اليوم'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await controller.blockFullDay(_selectedDate, reason: reasonCtrl.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تسجيل اليوم كإجازة / يوم محظور')),
        );
      }
    }
  }

  Future<void> _handleAvailableSlotTap(
    AppController controller,
    int slotIndex,
  ) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'فترة ${ArabicDateUtils.formatSlotRangeArabic(slotIndex)}',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppColors.gold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(ctx, 'book'),
              icon: const Icon(Icons.event_available),
              label: const Text('حجز موعد لزبون في هذه الفترة'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => Navigator.pop(ctx, 'block'),
              icon: const Icon(Icons.block),
              label: const Text('حظر هذه الفترة فقط'),
            ),
          ],
        ),
      ),
    );

    if (!mounted) return;
    if (action == 'book') {
      await _showCustomerPickerAndBook(controller, slotIndex);
    } else if (action == 'block') {
      try {
        await controller.blockSlot(_selectedDate, slotIndex, reason: 'محظورة يدويًا');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تم حظر الفترة')),
          );
        }
      } on SlotUnavailableException catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.message)),
          );
        }
      }
    }
  }

  Future<void> _showCustomerPickerAndBook(
    AppController controller,
    int slotIndex,
  ) async {
    String query = '';
    final selectedCustomer = await showModalBottomSheet<Customer>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final filtered = controller.customers.where((c) {
              if (query.trim().isEmpty) return true;
              final q = query.trim().toLowerCase();
              return c.name.toLowerCase().contains(q) ||
                  c.phone.contains(q) ||
                  c.normalizedPhone.contains(ArabicDateUtils.normalizePhone(q));
            }).toList();

            return SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.72,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'اختر الزبون للحجز',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            final created = await Navigator.push<Customer>(
                              ctx,
                              MaterialPageRoute(
                                builder: (_) => const CustomerFormScreen(returnCreated: true),
                              ),
                            );
                            if (created != null && ctx.mounted) {
                              Navigator.pop(ctx, created);
                            }
                          },
                          icon: const Icon(Icons.person_add),
                          label: const Text('زبون جديد'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      decoration: const InputDecoration(
                        hintText: 'ابحث بالاسم أو رقم الهاتف...',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (v) => setModalState(() => query = v),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: filtered.isEmpty
                          ? const Center(child: Text('لا يوجد زبائن مطابقون'))
                          : ListView.builder(
                              itemCount: filtered.length,
                              itemBuilder: (_, i) {
                                final c = filtered[i];
                                return ListTile(
                                  leading: const CircleAvatar(
                                    backgroundColor: AppColors.surfaceAlt,
                                    child: Icon(Icons.person, color: AppColors.gold),
                                  ),
                                  title: Text(c.name),
                                  subtitle: Directionality(
                                    textDirection: TextDirection.ltr,
                                    child: Text(c.phone, textAlign: TextAlign.right),
                                  ),
                                  onTap: () => Navigator.pop(ctx, c),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (selectedCustomer != null && mounted) {
      try {
        final appt = await controller.bookAppointment(
          customerId: selectedCustomer.id!,
          date: _selectedDate,
          slotIndex: slotIndex,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('تم حجز الموعد للزبون ${selectedCustomer.name}')),
          );
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AppointmentDetailsScreen(appointmentId: appt.id!),
            ),
          );
        }
      } on SlotUnavailableException catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final isFullDayBlocked = controller.blockedSlots.any(
      (b) => b.date == _selectedDate && b.isFullDay,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('التقويم والمواعيد'),
        actions: [
          IconButton(
            tooltip: 'اختر تاريخًا',
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_today, color: AppColors.gold),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('عرض يومي')),
                      ButtonSegment(value: true, label: Text('عرض أسبوعي')),
                    ],
                    selected: {_isWeeklyView},
                    onSelectionChanged: (s) => setState(() => _isWeeklyView = s.first),
                  ),
                ),
              ],
            ),
          ),
          if (!_isWeeklyView) ...[
            _DateNavigator(
              date: _selectedDate,
              isFullDayBlocked: isFullDayBlocked,
              onPrev: () => setState(() => _selectedDate = TimezoneService.addDays(_selectedDate, -1)),
              onNext: () => setState(() => _selectedDate = TimezoneService.addDays(_selectedDate, 1)),
              onToggleBlockDay: () => _toggleFullDayBlock(controller, isFullDayBlocked),
            ),
            Expanded(
              child: FutureBuilder<List<SlotInfo>>(
                future: controller.scheduling.getDaySlots(_selectedDate),
                builder: (context, snapshot) {
                  final slots = snapshot.data ?? [];
                  if (slots.isEmpty) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.gold),
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    itemCount: slots.length,
                    itemBuilder: (_, i) => _SlotCard(
                      slot: slots[i],
                      onTapAvailable: () => _handleAvailableSlotTap(controller, slots[i].slotIndex),
                      onTapBooked: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AppointmentDetailsScreen(
                              appointmentId: slots[i].appointment!.id!,
                            ),
                          ),
                        );
                      },
                      onUnblockSlot: () async {
                        await controller.unblockSlotOrDay(_selectedDate, slots[i].slotIndex);
                      },
                    ),
                  );
                },
              ),
            ),
          ] else
            Expanded(
              child: _WeeklyView(
                anchorDate: _selectedDate,
                onSelectDay: (d) => setState(() {
                  _selectedDate = d;
                  _isWeeklyView = false;
                }),
              ),
            ),
        ],
      ),
    );
  }
}

class _DateNavigator extends StatelessWidget {
  final String date;
  final bool isFullDayBlocked;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onToggleBlockDay;

  const _DateNavigator({
    required this.date,
    required this.isFullDayBlocked,
    required this.onPrev,
    required this.onNext,
    required this.onToggleBlockDay,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(onPressed: onPrev, icon: const Icon(Icons.chevron_right)),
              Expanded(
                child: Text(
                  ArabicDateUtils.formatArabicFullDate(date),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.gold,
                  ),
                ),
              ),
              IconButton(onPressed: onNext, icon: const Icon(Icons.chevron_left)),
            ],
          ),
          TextButton.icon(
            onPressed: onToggleBlockDay,
            icon: Icon(
              isFullDayBlocked ? Icons.lock_open : Icons.event_busy,
              color: isFullDayBlocked ? AppColors.available : AppColors.danger,
              size: 18,
            ),
            label: Text(
              isFullDayBlocked ? 'إلغاء حظر هذا اليوم' : 'حظر اليوم كاملًا / تسجيل إجازة',
              style: TextStyle(
                color: isFullDayBlocked ? AppColors.available : AppColors.danger,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SlotCard extends StatelessWidget {
  final SlotInfo slot;
  final VoidCallback onTapAvailable;
  final VoidCallback onTapBooked;
  final VoidCallback onUnblockSlot;

  const _SlotCard({
    required this.slot,
    required this.onTapAvailable,
    required this.onTapBooked,
    required this.onUnblockSlot,
  });

  @override
  Widget build(BuildContext context) {
    final timeStr = ArabicDateUtils.formatSlotRangeArabic(slot.slotIndex);

    Color borderColor = AppColors.border;
    String statusText = '';
    Color statusColor = AppColors.textSecondary;

    switch (slot.availability) {
      case SlotAvailability.available:
        borderColor = AppColors.available.withOpacity(0.45);
        statusText = 'متاح للحجز';
        statusColor = AppColors.available;
        break;
      case SlotAvailability.booked:
        borderColor = AppColors.gold.withOpacity(0.6);
        statusText = slot.customer?.name ?? 'محجوز';
        statusColor = AppColors.gold;
        break;
      case SlotAvailability.blocked:
        borderColor = AppColors.danger.withOpacity(0.4);
        statusText = slot.blockReason ?? 'محظور';
        statusColor = AppColors.danger;
        break;
      case SlotAvailability.holiday:
        statusText = 'إجازة أسبوعية';
        statusColor = AppColors.muted;
        break;
      case SlotAvailability.past:
        statusText = 'مضى وقتها';
        statusColor = AppColors.muted;
        break;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: borderColor),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: slot.availability == SlotAvailability.available
            ? onTapAvailable
            : slot.availability == SlotAvailability.booked
                ? onTapBooked
                : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Text(
                timeStr,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: slot.availability == SlotAvailability.past
                      ? AppColors.muted
                      : AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (slot.availability == SlotAvailability.booked &&
                        slot.appointment != null) ...[
                      const SizedBox(height: 6),
                      StatusBadge.appointment(slot.appointment!.status),
                    ],
                  ],
                ),
              ),
              if (slot.availability == SlotAvailability.available)
                const Icon(Icons.add_circle, color: AppColors.available)
              else if (slot.availability == SlotAvailability.booked)
                const Icon(Icons.chevron_left, color: AppColors.gold)
              else if (slot.availability == SlotAvailability.blocked &&
                  slot.blockReason != 'اليوم محظور')
                TextButton(
                  onPressed: onUnblockSlot,
                  child: const Text('فك الحظر'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeeklyView extends StatelessWidget {
  final String anchorDate;
  final ValueChanged<String> onSelectDay;

  const _WeeklyView({
    required this.anchorDate,
    required this.onSelectDay,
  });

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final days = List.generate(7, (i) => TimezoneService.addDays(anchorDate, i));

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: days.length,
      itemBuilder: (_, i) {
        final d = days[i];
        return FutureBuilder<List<SlotInfo>>(
          future: controller.scheduling.getDaySlots(d),
          builder: (context, snapshot) {
            final slots = snapshot.data ?? [];
            final booked = slots
                .where((s) => s.availability == SlotAvailability.booked)
                .toList();
            final available = slots
                .where((s) => s.availability == SlotAvailability.available)
                .length;
            final isHolidayOrBlocked = slots.isNotEmpty &&
                slots.every((s) =>
                    s.availability == SlotAvailability.holiday ||
                    s.availability == SlotAvailability.blocked);

            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => onSelectDay(d),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            ArabicDateUtils.formatArabicFullDate(d),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.gold,
                              fontSize: 15,
                            ),
                          ),
                          const Icon(Icons.chevron_left, color: AppColors.textSecondary),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (isHolidayOrBlocked)
                        const Text(
                          'يوم إجازة / محظور بالكامل',
                          style: TextStyle(color: AppColors.danger),
                        )
                      else
                        Text(
                          'محجوز: ${booked.length}  •  متاح: $available',
                          style: const TextStyle(color: AppColors.textSecondary),
                        ),
                      if (booked.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: booked.take(6).map((s) {
                            return Chip(
                              backgroundColor: AppColors.surfaceAlt,
                              label: Text(
                                '${ArabicDateUtils.formatSlotStartArabic(s.slotIndex)} (${s.customer?.name ?? ''})',
                                style: const TextStyle(fontSize: 12),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
