import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/appointment.dart';
import '../services/app_controller.dart';
import '../services/native_bridge.dart';
import '../services/scheduling_service.dart';
import '../services/whatsapp_service.dart';
import '../theme/app_theme.dart';
import '../utils/arabic_date_utils.dart';
import '../widgets/status_badge.dart';
import 'book_slot_screen.dart';
import 'customer_profile_screen.dart';

class AppointmentDetailsScreen extends StatefulWidget {
  final int appointmentId;

  const AppointmentDetailsScreen({super.key, required this.appointmentId});

  @override
  State<AppointmentDetailsScreen> createState() => _AppointmentDetailsScreenState();
}

class _AppointmentDetailsScreenState extends State<AppointmentDetailsScreen> {
  final TextEditingController _messageCtrl = TextEditingController();
  bool _messageInitialized = false;
  int? _lastLoadedSlot;
  String? _lastLoadedDate;

  @override
  void dispose() {
    _messageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final matches = controller.allAppointments.where((a) => a.id == widget.appointmentId);
    if (matches.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('تفاصيل الموعد')),
        body: const Center(child: Text('الموعد غير موجود')),
      );
    }

    final appt = matches.first;
    final customer = controller.customerById(appt.customerId);
    if (customer == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('تفاصيل الموعد')),
        body: const Center(child: Text('بيانات الزبون غير موجودة')),
      );
    }

    if (!_messageInitialized ||
        _lastLoadedSlot != appt.slotIndex ||
        _lastLoadedDate != appt.date) {
      _messageCtrl.text = WhatsAppService.buildConfirmationMessage(
        customer: customer,
        appointment: appt,
        settings: controller.settings,
      );
      _messageInitialized = true;
      _lastLoadedSlot = appt.slotIndex;
      _lastLoadedDate = appt.date;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('تفاصيل الموعد')),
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          customer.name,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: AppColors.gold,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CustomerProfileScreen(
                                customerId: customer.id!,
                              ),
                            ),
                          );
                        },
                        child: const Text('ملف الزبون'),
                      ),
                    ],
                  ),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      customer.phone,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                  const Divider(height: 24, color: AppColors.border),
                  Text(
                    '📅 ${ArabicDateUtils.formatArabicFullDate(appt.date)}',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '🕒 ${ArabicDateUtils.formatSlotRangeArabic(appt.slotIndex)} (بتوقيت تركيا)',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  if (appt.notes.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      '📝 ملاحظات: ${appt.notes}',
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      StatusBadge.appointment(appt.status),
                      StatusBadge.whatsapp(appt.whatsappStatus),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'تغيير حالة الموعد',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 8),
          Row(
            children: AppointmentStatus.values.map((st) {
              final selected = appt.status == st;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: ChoiceChip(
                    selected: selected,
                    label: Center(child: Text(st.labelAr)),
                    onSelected: (_) async {
                      try {
                        await controller.updateAppointmentStatus(appt.id!, st);
                      } on SlotUnavailableException catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(e.message)),
                          );
                        }
                      }
                    },
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => BookSlotScreen(
                    customer: customer,
                    rescheduleAppointmentId: appt.id!,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.edit_calendar),
            label: const Text('تعديل تاريخ أو وقت الموعد'),
          ),
          const SizedBox(height: 22),
          const Text(
            'رسالة تأكيد الموعد عبر واتساب (يدوي)',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: AppColors.gold,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _messageCtrl,
            maxLines: 7,
            decoration: const InputDecoration(
              labelText: 'نص الرسالة (قابل للتعديل قبل الفتح)',
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF25D366),
              foregroundColor: Colors.black,
            ),
            onPressed: () async {
              final opened = await WhatsAppService.openWhatsAppChat(
                phone: customer.phone,
                message: _messageCtrl.text,
              );
              if (!opened && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'تعذر فتح واتساب مباشرة. تم فتح قائمة المشاركة كبديل.',
                    ),
                  ),
                );
                await NativeBridge.shareText(_messageCtrl.text);
              }
            },
            icon: const Icon(Icons.chat),
            label: const Text('مشاركة تأكيد الموعد عبر واتساب'),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => NativeBridge.shareText(_messageCtrl.text),
                  icon: const Icon(Icons.share, size: 18),
                  label: const Text('مشاركة أخرى'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: _messageCtrl.text));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('تم نسخ نص الرسالة')),
                      );
                    }
                  },
                  icon: const Icon(Icons.copy, size: 18),
                  label: const Text('نسخ الرسالة'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'تسجيل حالة إرسال الرسالة يدويًا (بعد الإرسال في واتساب):',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: WhatsAppStatus.values.map((ws) {
              return ChoiceChip(
                selected: appt.whatsappStatus == ws,
                label: Text(ws.labelAr),
                onSelected: (_) => controller.updateWhatsAppStatus(appt.id!, ws),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
