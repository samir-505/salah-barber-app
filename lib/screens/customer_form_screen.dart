import 'package:flutter/material.dart';

import '../models/customer.dart';
import '../services/app_controller.dart';
import '../theme/app_theme.dart';
import 'customer_profile_screen.dart';

class CustomerFormScreen extends StatefulWidget {
  final Customer? existing;
  final bool returnCreated;

  const CustomerFormScreen({
    super.key,
    this.existing,
    this.returnCreated = false,
  });

  @override
  State<CustomerFormScreen> createState() => _CustomerFormScreenState();
}

class _CustomerFormScreenState extends State<CustomerFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _notesCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _phoneCtrl = TextEditingController(text: widget.existing?.phone ?? '+90');
    _notesCtrl = TextEditingController(text: widget.existing?.notes ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final controller = AppScope.of(context);
    final duplicate = await controller.checkDuplicatePhone(
      _phoneCtrl.text,
      excludeId: widget.existing?.id,
    );

    if (duplicate != null && mounted) {
      setState(() => _saving = false);
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('رقم الهاتف مسجل مسبقًا'),
          content: Text(
            'يوجد ملف زبون مسجل بهذا الرقم مسبقًا باسم:\n"${duplicate.name}" (${duplicate.phone}).\n\nلا يُنصح بإنشاء ملف مكرر.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('تعديل الرقم'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                if (widget.returnCreated) {
                  Navigator.pop(context, duplicate);
                } else {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CustomerProfileScreen(customerId: duplicate.id!),
                    ),
                  );
                }
              },
              child: const Text('فتح الملف الموجود'),
            ),
          ],
        ),
      );
      return;
    }

    final saved = await controller.saveCustomer(
      id: widget.existing?.id,
      name: _nameCtrl.text,
      phone: _phoneCtrl.text,
      notes: _notesCtrl.text,
    );

    if (!mounted) return;
    setState(() => _saving = false);

    if (widget.returnCreated) {
      Navigator.pop(context, saved);
    } else if (widget.existing == null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CustomerProfileScreen(customerId: saved.id!),
        ),
      );
    } else {
      Navigator.pop(context, saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'تعديل ملف الزبون' : 'إضافة زبون جديد'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'اسم الزبون *',
                prefixIcon: Icon(Icons.person),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'يرجى إدخال اسم الزبون';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(
                labelText: 'رقم الهاتف مع رمز الدولة *',
                hintText: '+905551234567',
                prefixIcon: Icon(Icons.phone),
              ),
              validator: (v) {
                if (v == null || v.replaceAll(RegExp(r'[^0-9]'), '').length < 8) {
                  return 'يرجى إدخال رقم هاتف صحيح مع رمز الدولة';
                }
                return null;
              },
            ),
            const SizedBox(height: 8),
            const Text(
              'مثال لتركيا: +90 ثم الرقم بدون صفر في البداية (مثل +905551234567).',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _notesCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'ملاحظات اختيارية',
                hintText: 'مثال: قصة معينة، يفضل ماكينة رقم 2...',
                prefixIcon: Icon(Icons.note_alt_outlined),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _saving ? null : _submit,
              icon: const Icon(Icons.save),
              label: Text(_saving ? 'جاري الحفظ...' : (isEdit ? 'حفظ التعديلات' : 'إنشاء ملف الزبون')),
            ),
          ],
        ),
      ),
    );
  }
}
