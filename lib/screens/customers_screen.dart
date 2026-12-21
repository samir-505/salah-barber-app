import 'package:flutter/material.dart';

import '../models/customer.dart';
import '../services/app_controller.dart';
import '../theme/app_theme.dart';
import '../utils/arabic_date_utils.dart';
import 'book_slot_screen.dart';
import 'customer_form_screen.dart';
import 'customer_profile_screen.dart';

class CustomersScreen extends StatefulWidget {
  final bool selectForBooking;

  const CustomersScreen({super.key, this.selectForBooking = false});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final query = _search.trim().toLowerCase();
    final normQuery = ArabicDateUtils.normalizePhone(_search);

    final filtered = controller.customers.where((c) {
      if (query.isEmpty) return true;
      return c.name.toLowerCase().contains(query) ||
          c.phone.toLowerCase().contains(query) ||
          (normQuery.isNotEmpty && c.normalizedPhone.contains(normQuery));
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.selectForBooking ? 'اختر زبونًا للحجز' : 'سجل الزبائن'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.gold,
        foregroundColor: AppColors.background,
        onPressed: () async {
          final created = await Navigator.push<Customer>(
            context,
            MaterialPageRoute(
              builder: (_) => CustomerFormScreen(returnCreated: widget.selectForBooking),
            ),
          );
          if (created != null && widget.selectForBooking && context.mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => BookSlotScreen(customer: created),
              ),
            );
          }
        },
        icon: const Icon(Icons.person_add),
        label: const Text('زبون جديد', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'ابحث باسم الزبون أو رقم هاتفه...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      controller.customers.isEmpty
                          ? 'لم يتم إضافة زبائن بعد.\nاضغط "زبون جديد" لإضافة أول زبون.'
                          : 'لا توجد نتائج مطابقة للبحث.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final customer = filtered[i];
                      final count = controller.allAppointments
                          .where((a) => a.customerId == customer.id)
                          .length;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: AppColors.surfaceAlt,
                            child: Icon(Icons.person, color: AppColors.gold),
                          ),
                          title: Text(
                            customer.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              customer.phone,
                              textAlign: TextAlign.right,
                              style: const TextStyle(color: AppColors.textSecondary),
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$count موعد',
                                style: const TextStyle(
                                  color: AppColors.gold,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(Icons.chevron_left, color: AppColors.textSecondary),
                            ],
                          ),
                          onTap: () {
                            if (widget.selectForBooking) {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => BookSlotScreen(customer: customer),
                                ),
                              );
                            } else {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => CustomerProfileScreen(
                                    customerId: customer.id!,
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
