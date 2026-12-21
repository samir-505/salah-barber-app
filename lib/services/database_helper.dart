import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/appointment.dart';
import '../models/blocked_slot.dart';
import '../models/customer.dart';
import '../models/shop_settings.dart';
import 'storage_interface.dart';

class SqliteBarberStorage implements BarberStorage {
  Database? _db;

  Future<Database> get _database async {
    if (_db != null) return _db!;
    await init();
    return _db!;
  }

  @override
  Future<void> init() async {
    if (_db != null) return;
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'salah_barber.db');
    _db = await openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE customers (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            phone TEXT NOT NULL,
            normalized_phone TEXT NOT NULL,
            notes TEXT NOT NULL DEFAULT '',
            created_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE INDEX idx_customers_phone ON customers(normalized_phone)
        ''');

        await db.execute('''
          CREATE TABLE appointments (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            customer_id INTEGER NOT NULL,
            date TEXT NOT NULL,
            slot_index INTEGER NOT NULL,
            status TEXT NOT NULL,
            whatsapp_status TEXT NOT NULL,
            notes TEXT NOT NULL DEFAULT '',
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            FOREIGN KEY (customer_id) REFERENCES customers(id) ON DELETE CASCADE
          )
        ''');

        await db.execute('''
          CREATE UNIQUE INDEX idx_active_slot
          ON appointments(date, slot_index)
          WHERE status != 'cancelled'
        ''');

        await db.execute('''
          CREATE TABLE blocked_slots (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            date TEXT NOT NULL,
            slot_index INTEGER NOT NULL,
            reason TEXT NOT NULL DEFAULT '',
            UNIQUE(date, slot_index)
          )
        ''');

        await db.execute('''
          CREATE TABLE shop_settings (
            id INTEGER PRIMARY KEY,
            shop_name TEXT NOT NULL,
            shop_address TEXT NOT NULL DEFAULT '',
            shop_phone TEXT NOT NULL DEFAULT '',
            weekly_holidays TEXT NOT NULL DEFAULT '',
            message_template TEXT NOT NULL
          )
        ''');

        await db.insert('shop_settings', const ShopSettings().toMap());
      },
    );
  }

  @override
  Future<List<Customer>> getAllCustomers() async {
    final db = await _database;
    final rows = await db.query('customers', orderBy: 'name COLLATE NOCASE ASC');
    return rows.map(Customer.fromMap).toList();
  }

  @override
  Future<Customer?> getCustomerById(int id) async {
    final db = await _database;
    final rows = await db.query('customers', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Customer.fromMap(rows.first);
  }

  @override
  Future<Customer?> findCustomerByNormalizedPhone(
    String normalizedPhone, {
    int? excludeId,
  }) async {
    final db = await _database;
    final rows = excludeId == null
        ? await db.query(
            'customers',
            where: 'normalized_phone = ?',
            whereArgs: [normalizedPhone],
          )
        : await db.query(
            'customers',
            where: 'normalized_phone = ? AND id != ?',
            whereArgs: [normalizedPhone, excludeId],
          );
    if (rows.isEmpty) return null;
    return Customer.fromMap(rows.first);
  }

  @override
  Future<Customer> insertCustomer(Customer customer) async {
    final db = await _database;
    final id = await db.insert('customers', customer.toMap());
    return customer.copyWith(id: id);
  }

  @override
  Future<void> updateCustomer(Customer customer) async {
    final db = await _database;
    await db.update(
      'customers',
      customer.toMap(),
      where: 'id = ?',
      whereArgs: [customer.id],
    );
  }

  @override
  Future<List<Appointment>> getAllAppointments() async {
    final db = await _database;
    final rows = await db.query('appointments', orderBy: 'date DESC, slot_index ASC');
    return rows.map(Appointment.fromMap).toList();
  }

  @override
  Future<List<Appointment>> getAppointmentsByDate(String date) async {
    final db = await _database;
    final rows = await db.query(
      'appointments',
      where: 'date = ?',
      whereArgs: [date],
      orderBy: 'slot_index ASC',
    );
    return rows.map(Appointment.fromMap).toList();
  }

  @override
  Future<List<Appointment>> getAppointmentsByDateRange(
    String startDate,
    String endDate,
  ) async {
    final db = await _database;
    final rows = await db.query(
      'appointments',
      where: 'date >= ? AND date <= ?',
      whereArgs: [startDate, endDate],
      orderBy: 'date ASC, slot_index ASC',
    );
    return rows.map(Appointment.fromMap).toList();
  }

  @override
  Future<List<Appointment>> getAppointmentsByCustomer(int customerId) async {
    final db = await _database;
    final rows = await db.query(
      'appointments',
      where: 'customer_id = ?',
      whereArgs: [customerId],
      orderBy: 'date DESC, slot_index DESC',
    );
    return rows.map(Appointment.fromMap).toList();
  }

  @override
  Future<Appointment?> getAppointmentById(int id) async {
    final db = await _database;
    final rows = await db.query('appointments', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Appointment.fromMap(rows.first);
  }

  @override
  Future<Appointment> insertAppointment(Appointment appointment) async {
    final db = await _database;
    final id = await db.insert('appointments', appointment.toMap());
    return appointment.copyWith(id: id);
  }

  @override
  Future<void> updateAppointment(Appointment appointment) async {
    final db = await _database;
    await db.update(
      'appointments',
      appointment.toMap(),
      where: 'id = ?',
      whereArgs: [appointment.id],
    );
  }

  @override
  Future<List<BlockedSlot>> getBlockedSlots() async {
    final db = await _database;
    final rows = await db.query('blocked_slots', orderBy: 'date ASC, slot_index ASC');
    return rows.map(BlockedSlot.fromMap).toList();
  }

  @override
  Future<List<BlockedSlot>> getBlockedSlotsForDate(String date) async {
    final db = await _database;
    final rows = await db.query(
      'blocked_slots',
      where: 'date = ?',
      whereArgs: [date],
    );
    return rows.map(BlockedSlot.fromMap).toList();
  }

  @override
  Future<BlockedSlot> insertBlockedSlot(BlockedSlot blocked) async {
    final db = await _database;
    final existing = await db.query(
      'blocked_slots',
      where: 'date = ? AND slot_index = ?',
      whereArgs: [blocked.date, blocked.slotIndex],
    );
    if (existing.isNotEmpty) {
      return BlockedSlot.fromMap(existing.first);
    }
    final id = await db.insert('blocked_slots', blocked.toMap());
    return BlockedSlot(
      id: id,
      date: blocked.date,
      slotIndex: blocked.slotIndex,
      reason: blocked.reason,
    );
  }

  @override
  Future<void> deleteBlockedSlot(int id) async {
    final db = await _database;
    await db.delete('blocked_slots', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> deleteBlockedByDateAndSlot(String date, int slotIndex) async {
    final db = await _database;
    await db.delete(
      'blocked_slots',
      where: 'date = ? AND slot_index = ?',
      whereArgs: [date, slotIndex],
    );
  }

  @override
  Future<ShopSettings> getShopSettings() async {
    final db = await _database;
    final rows = await db.query('shop_settings', where: 'id = 1');
    if (rows.isEmpty) {
      const def = ShopSettings();
      await db.insert('shop_settings', def.toMap());
      return def;
    }
    return ShopSettings.fromMap(rows.first);
  }

  @override
  Future<void> saveShopSettings(ShopSettings settings) async {
    final db = await _database;
    await db.insert(
      'shop_settings',
      settings.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> replaceAllData({
    required List<Customer> customers,
    required List<Appointment> appointments,
    required List<BlockedSlot> blockedSlots,
    required ShopSettings settings,
  }) async {
    final db = await _database;
    await db.transaction((txn) async {
      await txn.delete('appointments');
      await txn.delete('customers');
      await txn.delete('blocked_slots');
      await txn.delete('shop_settings');

      await txn.insert('shop_settings', settings.toMap());
      for (final c in customers) {
        await txn.insert('customers', c.toMap());
      }
      for (final a in appointments) {
        await txn.insert('appointments', a.toMap());
      }
      for (final b in blockedSlots) {
        await txn.insert('blocked_slots', b.toMap());
      }
    });
  }
}
