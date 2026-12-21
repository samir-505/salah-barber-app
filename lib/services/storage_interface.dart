import '../models/appointment.dart';
import '../models/blocked_slot.dart';
import '../models/customer.dart';
import '../models/shop_settings.dart';

abstract class BarberStorage {
  Future<void> init();

  // Customers
  Future<List<Customer>> getAllCustomers();
  Future<Customer?> getCustomerById(int id);
  Future<Customer?> findCustomerByNormalizedPhone(String normalizedPhone, {int? excludeId});
  Future<Customer> insertCustomer(Customer customer);
  Future<void> updateCustomer(Customer customer);

  // Appointments
  Future<List<Appointment>> getAllAppointments();
  Future<List<Appointment>> getAppointmentsByDate(String date);
  Future<List<Appointment>> getAppointmentsByDateRange(String startDate, String endDate);
  Future<List<Appointment>> getAppointmentsByCustomer(int customerId);
  Future<Appointment?> getAppointmentById(int id);
  Future<Appointment> insertAppointment(Appointment appointment);
  Future<void> updateAppointment(Appointment appointment);

  // Blocked Slots / Holidays
  Future<List<BlockedSlot>> getBlockedSlots();
  Future<List<BlockedSlot>> getBlockedSlotsForDate(String date);
  Future<BlockedSlot> insertBlockedSlot(BlockedSlot blocked);
  Future<void> deleteBlockedSlot(int id);
  Future<void> deleteBlockedByDateAndSlot(String date, int slotIndex);

  // Settings
  Future<ShopSettings> getShopSettings();
  Future<void> saveShopSettings(ShopSettings settings);

  // Backup / Restore
  Future<void> replaceAllData({
    required List<Customer> customers,
    required List<Appointment> appointments,
    required List<BlockedSlot> blockedSlots,
    required ShopSettings settings,
  });
}

class InMemoryBarberStorage implements BarberStorage {
  final List<Customer> _customers = [];
  final List<Appointment> _appointments = [];
  final List<BlockedSlot> _blockedSlots = [];
  ShopSettings _settings = const ShopSettings();

  int _nextCustomerId = 1;
  int _nextAppointmentId = 1;
  int _nextBlockedId = 1;

  @override
  Future<void> init() async {}

  @override
  Future<List<Customer>> getAllCustomers() async {
    return List<Customer>.from(_customers)..sort((a, b) => a.name.compareTo(b.name));
  }

  @override
  Future<Customer?> getCustomerById(int id) async {
    for (final c in _customers) {
      if (c.id == id) return c;
    }
    return null;
  }

  @override
  Future<Customer?> findCustomerByNormalizedPhone(
    String normalizedPhone, {
    int? excludeId,
  }) async {
    for (final c in _customers) {
      if (c.normalizedPhone == normalizedPhone && c.id != excludeId) {
        return c;
      }
    }
    return null;
  }

  @override
  Future<Customer> insertCustomer(Customer customer) async {
    final created = customer.copyWith(id: _nextCustomerId++);
    _customers.add(created);
    return created;
  }

  @override
  Future<void> updateCustomer(Customer customer) async {
    final index = _customers.indexWhere((c) => c.id == customer.id);
    if (index != -1) {
      _customers[index] = customer;
    }
  }

  @override
  Future<List<Appointment>> getAllAppointments() async {
    return List<Appointment>.from(_appointments);
  }

  @override
  Future<List<Appointment>> getAppointmentsByDate(String date) async {
    return _appointments.where((a) => a.date == date).toList()
      ..sort((a, b) => a.slotIndex.compareTo(b.slotIndex));
  }

  @override
  Future<List<Appointment>> getAppointmentsByDateRange(
    String startDate,
    String endDate,
  ) async {
    return _appointments
        .where((a) => a.date.compareTo(startDate) >= 0 && a.date.compareTo(endDate) <= 0)
        .toList();
  }

  @override
  Future<List<Appointment>> getAppointmentsByCustomer(int customerId) async {
    return _appointments.where((a) => a.customerId == customerId).toList()
      ..sort((a, b) {
        final cmp = b.date.compareTo(a.date);
        return cmp != 0 ? cmp : b.slotIndex.compareTo(a.slotIndex);
      });
  }

  @override
  Future<Appointment?> getAppointmentById(int id) async {
    for (final a in _appointments) {
      if (a.id == id) return a;
    }
    return null;
  }

  @override
  Future<Appointment> insertAppointment(Appointment appointment) async {
    final conflict = _appointments.any(
      (a) =>
          a.date == appointment.date &&
          a.slotIndex == appointment.slotIndex &&
          a.status != AppointmentStatus.cancelled,
    );
    if (conflict && appointment.status != AppointmentStatus.cancelled) {
      throw StateError('الفترة محجوزة مسبقًا');
    }
    final created = appointment.copyWith(id: _nextAppointmentId++);
    _appointments.add(created);
    return created;
  }

  @override
  Future<void> updateAppointment(Appointment appointment) async {
    final index = _appointments.indexWhere((a) => a.id == appointment.id);
    if (index == -1) return;
    if (appointment.status != AppointmentStatus.cancelled) {
      final conflict = _appointments.any(
        (a) =>
            a.id != appointment.id &&
            a.date == appointment.date &&
            a.slotIndex == appointment.slotIndex &&
            a.status != AppointmentStatus.cancelled,
      );
      if (conflict) {
        throw StateError('الفترة محجوزة مسبقًا');
      }
    }
    _appointments[index] = appointment;
  }

  @override
  Future<List<BlockedSlot>> getBlockedSlots() async {
    return List<BlockedSlot>.from(_blockedSlots);
  }

  @override
  Future<List<BlockedSlot>> getBlockedSlotsForDate(String date) async {
    return _blockedSlots.where((b) => b.date == date).toList();
  }

  @override
  Future<BlockedSlot> insertBlockedSlot(BlockedSlot blocked) async {
    final existing = _blockedSlots.where(
      (b) => b.date == blocked.date && b.slotIndex == blocked.slotIndex,
    );
    if (existing.isNotEmpty) return existing.first;
    final created = BlockedSlot(
      id: _nextBlockedId++,
      date: blocked.date,
      slotIndex: blocked.slotIndex,
      reason: blocked.reason,
    );
    _blockedSlots.add(created);
    return created;
  }

  @override
  Future<void> deleteBlockedSlot(int id) async {
    _blockedSlots.removeWhere((b) => b.id == id);
  }

  @override
  Future<void> deleteBlockedByDateAndSlot(String date, int slotIndex) async {
    _blockedSlots.removeWhere((b) => b.date == date && b.slotIndex == slotIndex);
  }

  @override
  Future<ShopSettings> getShopSettings() async => _settings;

  @override
  Future<void> saveShopSettings(ShopSettings settings) async {
    _settings = settings;
  }

  @override
  Future<void> replaceAllData({
    required List<Customer> customers,
    required List<Appointment> appointments,
    required List<BlockedSlot> blockedSlots,
    required ShopSettings settings,
  }) async {
    _customers
      ..clear()
      ..addAll(customers);
    _appointments
      ..clear()
      ..addAll(appointments);
    _blockedSlots
      ..clear()
      ..addAll(blockedSlots);
    _settings = settings;
    _nextCustomerId =
        customers.fold<int>(0, (p, c) => (c.id ?? 0) > p ? c.id! : p) + 1;
    _nextAppointmentId =
        appointments.fold<int>(0, (p, a) => (a.id ?? 0) > p ? a.id! : p) + 1;
    _nextBlockedId =
        blockedSlots.fold<int>(0, (p, b) => (b.id ?? 0) > p ? b.id! : p) + 1;
  }
}
