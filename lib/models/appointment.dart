enum AppointmentStatus {
  upcoming('upcoming', 'قادم'),
  completed('completed', 'مكتمل'),
  cancelled('cancelled', 'ملغي');

  final String code;
  final String labelAr;
  const AppointmentStatus(this.code, this.labelAr);

  static AppointmentStatus fromCode(String? code) {
    return AppointmentStatus.values.firstWhere(
      (e) => e.code == code,
      orElse: () => AppointmentStatus.upcoming,
    );
  }
}

enum WhatsAppStatus {
  pending('pending', 'بانتظار الإرسال'),
  sent('sent', 'تم الإرسال'),
  notSent('not_sent', 'لم تُرسل');

  final String code;
  final String labelAr;
  const WhatsAppStatus(this.code, this.labelAr);

  static WhatsAppStatus fromCode(String? code) {
    return WhatsAppStatus.values.firstWhere(
      (e) => e.code == code,
      orElse: () => WhatsAppStatus.pending,
    );
  }
}

class Appointment {
  final int? id;
  final int customerId;
  final String date; // YYYY-MM-DD
  final int slotIndex; // 0..23
  final AppointmentStatus status;
  final WhatsAppStatus whatsappStatus;
  final String notes;
  final String createdAt;
  final String updatedAt;

  const Appointment({
    this.id,
    required this.customerId,
    required this.date,
    required this.slotIndex,
    this.status = AppointmentStatus.upcoming,
    this.whatsappStatus = WhatsAppStatus.pending,
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
  });

  Appointment copyWith({
    int? id,
    int? customerId,
    String? date,
    int? slotIndex,
    AppointmentStatus? status,
    WhatsAppStatus? whatsappStatus,
    String? notes,
    String? createdAt,
    String? updatedAt,
  }) {
    return Appointment(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      date: date ?? this.date,
      slotIndex: slotIndex ?? this.slotIndex,
      status: status ?? this.status,
      whatsappStatus: whatsappStatus ?? this.whatsappStatus,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'customer_id': customerId,
      'date': date,
      'slot_index': slotIndex,
      'status': status.code,
      'whatsapp_status': whatsappStatus.code,
      'notes': notes,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory Appointment.fromMap(Map<String, dynamic> map) {
    return Appointment(
      id: map['id'] as int?,
      customerId: map['customer_id'] as int,
      date: (map['date'] ?? '') as String,
      slotIndex: map['slot_index'] as int,
      status: AppointmentStatus.fromCode(map['status'] as String?),
      whatsappStatus: WhatsAppStatus.fromCode(map['whatsapp_status'] as String?),
      notes: (map['notes'] ?? '') as String,
      createdAt: (map['created_at'] ?? '') as String,
      updatedAt: (map['updated_at'] ?? '') as String,
    );
  }
}
