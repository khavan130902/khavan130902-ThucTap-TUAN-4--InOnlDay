import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:flutter/foundation.dart';

class DBHelper {
  static Database? _db;
  static const _dbName = "in_old_days.db";
  static const _dbVersion = 4;

  /// Gọi ở main.dart
  static Future<void> prepareDatabaseFromAssets() async {
    try {
      if (_db != null && _db!.isOpen) await _db!.close();
      _db = await _initDB();
      if (kDebugMode) debugPrint("✅ DB khởi tạo thành công!");
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint("❌ Lỗi init DB: $e");
        debugPrintStack(stackTrace: st);
      }
      rethrow;
    }
  }

  static Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    _db = await _initDB();
    return _db!;
  }

  static Future<Database> _initDB() async {
    final dbDir = await getDatabasesPath();
    final path = join(dbDir, _dbName);
    final file = File(path);

    if (!(await file.exists())) {
      if (kDebugMode) debugPrint("⏳ Copy DB lần đầu...");
      await _copyDBFromAssets(path);
    } else {
      Database? tempDb;
      try {
        tempDb = await openReadOnlyDatabase(path);
        final oldVersion = await tempDb.getVersion();
        await tempDb.close();

        if (oldVersion < _dbVersion) {
          if (kDebugMode) debugPrint("⚡ Upgrade DB $oldVersion → $_dbVersion");
          if (_db != null && _db!.isOpen) {
            await _db!.close();
            _db = null;
          }
          await _copyDBFromAssets(path, force: true);
        }
      } on DatabaseException catch (e) {
        if (kDebugMode) debugPrint("⚠️ DB lỗi: $e → copy lại");
        if (tempDb != null && tempDb.isOpen) await tempDb.close();
        if (_db != null && _db!.isOpen) await _db!.close();
        _db = null;
        await _copyDBFromAssets(path, force: true);
      }
    }

    return await openDatabase(
      path,
      version: _dbVersion,
      onUpgrade: (db, oldV, newV) async {
        if (kDebugMode) debugPrint("✨ [onUpgrade] schema update nếu cần");
      },
      onDowngrade: onDatabaseDowngradeDelete,
    );
  }

  static Future<void> _copyDBFromAssets(String path,
      {bool force = false}) async {
    final file = File(path);
    if (force && await file.exists()) {
      try {
        await file.delete(recursive: true);
        if (kDebugMode) debugPrint("🔄 Xoá DB cũ, copy lại...");
      } catch (e) {
        if (kDebugMode) debugPrint("⚠️ Lỗi xoá DB cũ: $e");
      }
    }

    ByteData data = await rootBundle.load("assets/$_dbName");
    final bytes =
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);

    await file.writeAsBytes(bytes, flush: true);
    if (kDebugMode) debugPrint("✅ Copy DB vào $path");
  }

  // ================== 📅 HÀM TRUY VẤN EVENTS ==================
  static Future<List<int>> availableYears() async {
    final db = await database;
    final res = await db
        .rawQuery('SELECT DISTINCT year FROM events ORDER BY year ASC');
    return res
        .map((r) => int.tryParse(r['year']?.toString() ?? '0') ?? 0)
        .toList();
  }

  static Future<List<DateTime>> daysWithEventsInYear(int year) async {
    final db = await database;
    final res = await db.rawQuery(
      "SELECT DISTINCT date(date) AS d FROM events WHERE year = ? ORDER BY d ASC",
      [year],
    );
    return res
        .map((r) =>
    DateTime.tryParse(r['d'] as String? ?? '') ?? DateTime.now())
        .toList();
  }

  static Future<List<Map<String, dynamic>>> eventsOfDate(
      int year, int month, int day) async {
    final db = await database;
    final dateStr =
        '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';

    return await db.rawQuery('''
      SELECT e.event_id, e.title, e.description, e.date, e.year, 
             e.image_url, e.source, e.location_id,
             l.latitude, l.longitude, l.name AS location_name, l.region
      FROM events e
      LEFT JOIN locations l ON e.location_id = l.location_id
      WHERE date(e.date) = ?
      ORDER BY e.date ASC
    ''', [dateStr]);
  }

  static Future<Map<String, dynamic>?> getEventById(int id) async {
    final db = await database;
    final res = await db.rawQuery('''
      SELECT e.event_id, e.title, e.description, e.date, e.year, 
             e.image_url, e.source, e.location_id,
             l.latitude, l.longitude, l.name AS location_name, l.region
      FROM events e
      LEFT JOIN locations l ON e.location_id = l.location_id
      WHERE e.event_id = ?
      LIMIT 1
    ''', [id]);
    return res.isNotEmpty ? res.first : null;
  }

  static Future<List<Map<String, dynamic>>> eventsOfYear(int year) async {
    final db = await database;
    return await db.rawQuery('''
      SELECT e.event_id, e.title, e.description, e.date, e.year, 
             e.image_url, e.source, e.location_id,
             l.latitude, l.longitude, l.name AS location_name, l.region
      FROM events e
      LEFT JOIN locations l ON e.location_id = l.location_id
      WHERE e.year = ?
      ORDER BY e.date ASC
    ''', [year]);
  }

  static Future<List<Map<String, dynamic>>> getAllEvents() async {
    final db = await database;
    return await db.rawQuery('''
      SELECT e.event_id, e.title, e.description, e.date, e.year, 
             e.image_url, e.source, e.location_id,
             l.latitude, l.longitude, l.name AS location_name, l.region
      FROM events e
      LEFT JOIN locations l ON e.location_id = l.location_id
      ORDER BY e.date ASC
    ''');
  }

  static Future<List<Map<String, dynamic>>> eventsOfMonth(
      int year, int month) async {
    final db = await database;
    final start =
        "${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-01";
    final endMonth = month == 12 ? 1 : month + 1;
    final endYear = month == 12 ? year + 1 : year;
    final end =
        "${endYear.toString().padLeft(4, '0')}-${endMonth.toString().padLeft(2, '0')}-01";

    return await db.rawQuery('''
      SELECT e.event_id, e.title, e.description, e.date, e.year, 
             e.image_url, e.source, e.location_id,
             l.latitude, l.longitude, l.name AS location_name, l.region
      FROM events e
      LEFT JOIN locations l ON e.location_id = l.location_id
      WHERE date(e.date) >= ? AND date(e.date) < ?
      ORDER BY e.date ASC
    ''', [start, end]);
  }

  // ================== 📍 LOCATIONS ==================
  static Future<Map<String, dynamic>?> getLocationById(int id) async {
    final db = await database;
    final res = await db
        .query('locations', where: "location_id = ?", whereArgs: [id], limit: 1);
    return res.isNotEmpty ? res.first : null;
  }

  static Future<List<Map<String, dynamic>>> getAllLocations() async {
    final db = await database;
    return await db.query('locations', orderBy: "name ASC");
  }

  // ================== 🖼 DEBUG: In ra tất cả ảnh ==================
  static Future<void> debugPrintAllImages() async {
    final db = await database;
    final res = await db.rawQuery("SELECT event_id, image_url FROM events LIMIT 20");
    for (var row in res) {
      debugPrint("📷 Event ${row['event_id']}: ${row['image_url']}");
    }
  }
}
