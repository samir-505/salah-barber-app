import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/shop_settings.dart';
import '../services/app_controller.dart';
import '../services/native_bridge.dart';
import '../theme/app_theme.dart';
import '../utils/arabic_date_utils.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _addressCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _templateCtrl;
  late List<int> _holidays;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      final s = AppScope.of(context).settings;
      _nameCtrl = TextEditingController(text: s.shopName);
      _addressCtrl = TextEditingController(text: s.shopAddress);
      _phoneCtrl = TextEditingController(text: s.shopPhone);
      _templateCtrl = TextEditingController(text: s.messageTemplate);
      _holidays = List<int>.from(s.weeklyHolidays);
      _loaded = true;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _addressCtrl.dispose();
    _phoneCtrl.dispose();
    _templateCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveSettings() async {
    final controller = AppScope.of(context);
    await controller.saveSettings(
      ShopSettings(
        shopName: _nameCtrl.text.trim().isEmpty ? 'الحلاق صلاح' : _nameCtrl.text.trim(),
        shopAddress: _addressCtrl.text.trim(),
        shopPhone: _phoneCtrl.text.trim(),
        weeklyHolidays: _holidays,
        messageTemplate: _templateCtrl.text.trim().isEmpty
            ? ShopSettings.defaultTemplate
            : _templateCtrl.text,
      ),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حفظ إعدادات المحل')),
      );
    }
  }

  Future<void> _exportBackup() async {
    final controller = AppScope.of(context);
    final json = await controller.exportBackupJson();
    final saved = await NativeBridge.saveBackupFile(json, 'salah_barber_backup.json');
    if (saved && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حفظ النسخة الاحتياطية بنجاح')),
      );
      return;
    }
    await Clipboard.setData(ClipboardData(text: json));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم نسخ النسخة الاحتياطية إلى الحافظة (JSON)'),
        ),
      );
    }
  }

  Future<void> _restoreFromFile() async {
    final json = await NativeBridge.pickBackupFile();
    if (json == null || json.trim().isEmpty) return;
    await _confirmAndRestore(json);
  }

  Future<void> _restoreFromText() async {
    final pasteCtrl = TextEditingController();
    final json = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('استعادة من نص JSON'),
        content: TextField(
          controller: pasteCtrl,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: 'الصق محتوى النسخة الاحتياطية هنا...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, pasteCtrl.text),
            child: const Text('استعادة'),
          ),
        ],
      ),
    );
    if (json != null && json.trim().isNotEmpty) {
      await _confirmAndRestore(json);
    }
  }

  Future<void> _confirmAndRestore(String json) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد الاستعادة'),
        content: const Text(
          'ستحل بيانات النسخة الاحتياطية محل البيانات الحالية على الهاتف. هل تريد المتابعة؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('تراجع'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('تأكيد الاستعادة'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final controller = AppScope.of(context);
    try {
      await controller.restoreBackupJson(json);
      if (mounted) {
        setState(() {
          _nameCtrl.text = controller.settings.shopName;
          _addressCtrl.text = controller.settings.shopAddress;
          _phoneCtrl.text = controller.settings.shopPhone;
          _templateCtrl.text = controller.settings.messageTemplate;
          _holidays = List<int>.from(controller.settings.weeklyHolidays);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تمت استعادة النسخة الاحتياطية بنجاح')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('فشلت الاستعادة: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final fullDayHolidays =
        controller.blockedSlots.where((b) => b.isFullDay).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('إعدادات المحل')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'بيانات المحل',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.gold),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: 'اسم المحل'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _addressCtrl,
            decoration: const InputDecoration(
              labelText: 'عنوان المحل (اختياري — يظهر في رسالة واتساب)',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(labelText: 'رقم تواصل المحل'),
          ),
          const SizedBox(height: 18),
          const Text(
            'أيام الإجازة الأسبوعية الثابتة',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.gold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(7, (idx) {
              final weekday = idx + 1;
              final selected = _holidays.contains(weekday);
              return FilterChip(
                selected: selected,
                label: Text(ArabicDateUtils.weekdayName(weekday)),
                onSelected: (val) {
                  setState(() {
                    if (val) {
                      _holidays.add(weekday);
                    } else {
                      _holidays.remove(weekday);
                    }
                  });
                },
              );
            }),
          ),
          const SizedBox(height: 18),
          const Text(
            'قالب رسالة واتساب الافتراضي',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.gold),
          ),
          const SizedBox(height: 6),
          const Text(
            'المتغيرات المدعومة: {اسم الزبون}، {اليوم والتاريخ}، {الوقت}، {عنوان المحل إذا كان مضافًا}',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _templateCtrl,
            maxLines: 7,
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _saveSettings,
            icon: const Icon(Icons.save),
            label: const Text('حفظ الإعدادات'),
          ),
          const SizedBox(height: 22),
          const Text(
            'أيام الإجازة والحظر المسجلة',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.gold),
          ),
          const SizedBox(height: 8),
          if (fullDayHolidays.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'لا توجد أيام إجازة خاصة محجوزة حاليًا (يمكنك إضافتها من شاشة التقويم).',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else
            ...fullDayHolidays.map(
              (b) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(ArabicDateUtils.formatArabicFullDate(b.date)),
                  subtitle: Text(b.reason.isEmpty ? 'إجازة' : b.reason),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                    onPressed: () => controller.unblockSlotOrDay(b.date, b.slotIndex),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 22),
          const Text(
            'النسخ الاحتياطي المحلي واستعادة البيانات',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.gold),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _exportBackup,
            icon: const Icon(Icons.download),
            label: const Text('تصدير نسخة احتياطية (JSON)'),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _restoreFromFile,
                  icon: const Icon(Icons.upload_file),
                  label: const Text('استعادة من ملف'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _restoreFromText,
                  icon: const Icon(Icons.paste),
                  label: const Text('استعادة من نص'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
