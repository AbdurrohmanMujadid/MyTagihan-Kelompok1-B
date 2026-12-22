import 'package:sqflite/sqflite.dart';

import '../models/bill_model.dart';

class LocalDbService {
  LocalDbService._internal();

  static final LocalDbService instance = LocalDbService._internal();

  factory LocalDbService() => instance;

  static const String _dbName = 'mytagihan.db';
  static const int _dbVersion = 1;
  static const String _tableBills = 'bills';

  Database? _database;
  Future<Database>? _initFuture;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) {
      return existing;
    }

    _initFuture ??= _initDatabase();
    try {
      final db = await _initFuture!;
      _database = db;
      return db;
    } catch (_) {
      _initFuture = null;
      rethrow;
    }
  }

  Future<Database> _initDatabase() async {
    final dbDir = await getDatabasesPath();
    final path = dbDir.endsWith('/') ? '$dbDir$_dbName' : '$dbDir/$_dbName';

    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableBills (
            id TEXT PRIMARY KEY,
            userId TEXT NOT NULL,
            title TEXT NOT NULL,
            category TEXT NOT NULL,
            amount INTEGER NOT NULL,
            dueDate TEXT NOT NULL,
            cycle TEXT NOT NULL,
            isPaid INTEGER NOT NULL DEFAULT 0,
            remindDaysBefore INTEGER NOT NULL DEFAULT 1,
            notificationId INTEGER NOT NULL,
            notes TEXT,
            updatedAt TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE INDEX idx_bills_user_due
          ON $_tableBills (userId, dueDate)
        ''');
      },
    );
  }

  Future<void> upsertBill(BillModel bill) async {
    final db = await database;
    await db.insert(
      _tableBills,
      bill.toSqliteMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertBills(List<BillModel> bills) async {
    if (bills.isEmpty) return;

    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final bill in bills) {
        batch.insert(
          _tableBills,
          bill.toSqliteMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<BillModel>> getBillsByUser(String userId) async {
    final db = await database;
    final rows = await db.query(
      _tableBills,
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'dueDate ASC',
    );
    return rows.map((row) => BillModel.fromMap(row)).toList();
  }

  Future<BillModel?> getBillById(
    String id, {
    required String userId,
  }) async {
    final db = await database;
    final rows = await db.query(
      _tableBills,
      where: 'id = ? AND userId = ?',
      whereArgs: [id, userId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return BillModel.fromMap(rows.first);
  }

  Future<int> updateBill(BillModel bill) async {
    final db = await database;
    return db.update(
      _tableBills,
      bill.toSqliteMap(),
      where: 'id = ? AND userId = ?',
      whereArgs: [bill.id, bill.userId],
    );
  }

  Future<int> updatePaidStatus({
    required String id,
    required String userId,
    required bool isPaid,
    required DateTime updatedAt,
  }) async {
    final db = await database;
    return db.update(
      _tableBills,
      {
        'isPaid': isPaid ? 1 : 0,
        'updatedAt': updatedAt.toIso8601String(),
      },
      where: 'id = ? AND userId = ?',
      whereArgs: [id, userId],
    );
  }

  Future<int> deleteBill(
    String id, {
    required String userId,
  }) async {
    final db = await database;
    return db.delete(
      _tableBills,
      where: 'id = ? AND userId = ?',
      whereArgs: [id, userId],
    );
  }

  /// Mengganti seluruh cache lokal milik satu user dengan data terbaru dari cloud.
  Future<void> replaceBillsForUser(
    String userId,
    List<BillModel> bills,
  ) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(
        _tableBills,
        where: 'userId = ?',
        whereArgs: [userId],
      );

      final batch = txn.batch();
      for (final bill in bills) {
        if (bill.userId != userId) continue;
        batch.insert(
          _tableBills,
          bill.toSqliteMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<int> deleteAllBillsForUser(String userId) async {
    final db = await database;
    return db.delete(
      _tableBills,
      where: 'userId = ?',
      whereArgs: [userId],
    );
  }

  Future<void> close() async {
    final db = _database;
    _database = null;
    _initFuture = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }
}