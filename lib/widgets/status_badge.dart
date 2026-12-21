import 'package:flutter/material.dart';

import '../models/appointment.dart';
import '../theme/app_theme.dart';

class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  factory StatusBadge.appointment(AppointmentStatus status) {
    switch (status) {
      case AppointmentStatus.upcoming:
        return const StatusBadge(
          label: 'قادم',
          color: AppColors.gold,
          icon: Icons.schedule,
        );
      case AppointmentStatus.completed:
        return const StatusBadge(
          label: 'مكتمل',
          color: AppColors.completed,
          icon: Icons.check_circle_outline,
        );
      case AppointmentStatus.cancelled:
        return const StatusBadge(
          label: 'ملغي',
          color: AppColors.danger,
          icon: Icons.cancel_outlined,
        );
    }
  }

  factory StatusBadge.whatsapp(WhatsAppStatus status) {
    switch (status) {
      case WhatsAppStatus.pending:
        return const StatusBadge(
          label: 'واتساب: بانتظار الإرسال',
          color: AppColors.copper,
          icon: Icons.hourglass_top,
        );
      case WhatsAppStatus.sent:
        return const StatusBadge(
          label: 'واتساب: تم الإرسال',
          color: AppColors.available,
          icon: Icons.done_all,
        );
      case WhatsAppStatus.notSent:
        return const StatusBadge(
          label: 'واتساب: لم تُرسل',
          color: AppColors.muted,
          icon: Icons.chat_bubble_outline,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
