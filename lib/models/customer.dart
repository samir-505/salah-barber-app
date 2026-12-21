class Customer {
  final int? id;
  final String name;
  final String phone;
  final String normalizedPhone;
  final String notes;
  final String createdAt;

  const Customer({
    this.id,
    required this.name,
    required this.phone,
    required this.normalizedPhone,
    this.notes = '',
    required this.createdAt,
  });

  Customer copyWith({
    int? id,
    String? name,
    String? phone,
    String? normalizedPhone,
    String? notes,
    String? createdAt,
  }) {
    return Customer(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      normalizedPhone: normalizedPhone ?? this.normalizedPhone,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'phone': phone,
      'normalized_phone': normalizedPhone,
      'notes': notes,
      'created_at': createdAt,
    };
  }

  factory Customer.fromMap(Map<String, dynamic> map) {
    return Customer(
      id: map['id'] as int?,
      name: (map['name'] ?? '') as String,
      phone: (map['phone'] ?? '') as String,
      normalizedPhone: (map['normalized_phone'] ?? '') as String,
      notes: (map['notes'] ?? '') as String,
      createdAt: (map['created_at'] ?? '') as String,
    );
  }
}
