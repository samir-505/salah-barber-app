import 'package:url_launcher/url_launcher.dart';

import '../models/appointment.dart';
import '../models/customer.dart';
import '../models/shop_settings.dart';
import '../utils/arabic_date_utils.dart';

class WhatsAppService {
  static String buildConfirmationMessage({
    required Customer customer,
    required Appointment appointment,
    required ShopSettings settings,
  }) {
    final dateText = ArabicDateUtils.formatArabicFullDate(appointment.date);
    final timeText = ArabicDateUtils.formatSlotStartArabic(appointment.slotIndex);
    final address = settings.shopAddress.trim();

    var text = settings.messageTemplate;
    text = text.replaceAll('{اسم الزبون}', customer.name);
    text = text.replaceAll('{اليوم والتاريخ}', dateText);
    text = text.replaceAll('{الوقت}', timeText);

    if (address.isEmpty) {
      text = text.replaceAll('📍 {عنوان المحل إذا كان مضافًا}\n', '');
      text = text.replaceAll('📍 {عنوان المحل إذا كان مضافًا}', '');
      text = text.replaceAll('{عنوان المحل إذا كان مضافًا}', '');
    } else {
      text = text.replaceAll('{عنوان المحل إذا كان مضافًا}', address);
    }

    return text.trim();
  }

  static Future<bool> openWhatsAppChat({
    required String phone,
    required String message,
  }) async {
    final cleanPhone = ArabicDateUtils.formatPhoneForWaMe(phone);
    if (cleanPhone.isEmpty) return false;

    final encodedText = Uri.encodeComponent(message);
    final uri = Uri.parse('https://wa.me/$cleanPhone?text=$encodedText');

    try {
      return await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }
}
