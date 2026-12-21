class ShopSettings {
  static const String defaultTemplate =
      '💈✨ موعدك عند الحلاق صلاح ✨💈\n'
      'مرحبًا {اسم الزبون}،\n'
      'يسعدنا تأكيد موعدك:\n'
      '📅 {اليوم والتاريخ}\n'
      '🕒 {الوقت} — بتوقيت تركيا\n'
      '📍 {عنوان المحل إذا كان مضافًا}\n'
      'ننتظرك بكل سرور! إذا احتجت إلى تعديل الموعد، يرجى التواصل مع صلاح.';

  final String shopName;
  final String shopAddress;
  final String shopPhone;
  final List<int> weeklyHolidays; // 1=Mon .. 7=Sun (DateTime.weekday)
  final String messageTemplate;

  const ShopSettings({
    this.shopName = 'الحلاق صلاح',
    this.shopAddress = '',
    this.shopPhone = '',
    this.weeklyHolidays = const [],
    this.messageTemplate = defaultTemplate,
  });

  ShopSettings copyWith({
    String? shopName,
    String? shopAddress,
    String? shopPhone,
    List<int>? weeklyHolidays,
    String? messageTemplate,
  }) {
    return ShopSettings(
      shopName: shopName ?? this.shopName,
      shopAddress: shopAddress ?? this.shopAddress,
      shopPhone: shopPhone ?? this.shopPhone,
      weeklyHolidays: weeklyHolidays ?? this.weeklyHolidays,
      messageTemplate: messageTemplate ?? this.messageTemplate,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': 1,
      'shop_name': shopName,
      'shop_address': shopAddress,
      'shop_phone': shopPhone,
      'weekly_holidays': weeklyHolidays.join(','),
      'message_template': messageTemplate,
    };
  }

  factory ShopSettings.fromMap(Map<String, dynamic> map) {
    final rawHolidays = (map['weekly_holidays'] ?? '') as String;
    final holidays = rawHolidays
        .split(',')
        .where((e) => e.trim().isNotEmpty)
        .map((e) => int.tryParse(e.trim()))
        .whereType<int>()
        .toList();

    return ShopSettings(
      shopName: (map['shop_name'] ?? 'الحلاق صلاح') as String,
      shopAddress: (map['shop_address'] ?? '') as String,
      shopPhone: (map['shop_phone'] ?? '') as String,
      weeklyHolidays: holidays,
      messageTemplate: (map['message_template'] ?? defaultTemplate) as String,
    );
  }
}
