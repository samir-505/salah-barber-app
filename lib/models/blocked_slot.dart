class BlockedSlot {
  static const int fullDayIndex = -1;

  final int? id;
  final String date; // YYYY-MM-DD
  final int slotIndex; // -1 = يوم كامل، 0..23 = فترة محددة
  final String reason;

  const BlockedSlot({
    this.id,
    required this.date,
    required this.slotIndex,
    this.reason = '',
  });

  bool get isFullDay => slotIndex == fullDayIndex;

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'date': date,
      'slot_index': slotIndex,
      'reason': reason,
    };
  }

  factory BlockedSlot.fromMap(Map<String, dynamic> map) {
    return BlockedSlot(
      id: map['id'] as int?,
      date: (map['date'] ?? '') as String,
      slotIndex: map['slot_index'] as int,
      reason: (map['reason'] ?? '') as String,
    );
  }
}
