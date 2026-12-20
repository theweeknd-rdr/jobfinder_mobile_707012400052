import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/lamaran.dart';
import '../models/lowongan.dart';
import '../models/user.dart';

class SessionData {
  final String token;
  final User user;

  const SessionData({
    required this.token,
    required this.user,
  });
}

class LocalDb {
  static const String dbName = 'jobfinder.db';
  static const int dbVersion = 1;

  static const String tableSession = 'session';
  static const String tableSettings = 'settings';
  static const String tableLowongan = 'lowongan';
  static const String tableLamaran = 'lamaran';

  static const String keyDarkMode = 'is_dark_mode';
  static const String keyLastSync = 'last_sync';

  Database? _database;

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) return _database!;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, dbName);
    _database = await openDatabase(
      fullPath,
      version: dbVersion,
      onCreate: _onCreate,
    );
    return _database!;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableSession (
        id INTEGER PRIMARY KEY,
        token TEXT NOT NULL,
        user_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        email TEXT NOT NULL,
        role TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableSettings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableLowongan (
        id INTEGER PRIMARY KEY,
        posisi TEXT NOT NULL,
        perusahaan TEXT NOT NULL,
        lokasi_kerja TEXT NOT NULL,
        deskripsi TEXT,
        gaji INTEGER,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableLamaran (
        id INTEGER PRIMARY KEY,
        user_id INTEGER NOT NULL,
        lowongan_id INTEGER NOT NULL,
        deskripsi_lamaran TEXT NOT NULL,
        nama_cv TEXT,
        cv_url TEXT,
        lowongan_posisi TEXT,
        lowongan_perusahaan TEXT,
        user_name TEXT,
        created_at TEXT NOT NULL
      )
    ''');
  }

  // SESSION CRUD
  Future<void> saveSession(String token, User user) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(tableSession);
      await txn.insert(
        tableSession,
        {
          'id': 1,
          'token': token,
          'user_id': user.id,
          'name': user.name,
          'email': user.email,
          'role': user.role,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<SessionData?> getSession() async {
    final db = await database;
    final rows = await db.query(tableSession, limit: 1);
    if (rows.isEmpty) return null;
    final row = rows.first;
    final token = row['token']?.toString() ?? '';
    if (token.isEmpty) return null;
    final user = User.fromMap({
      'id': row['user_id'],
      'name': row['name'],
      'email': row['email'],
      'role': row['role'],
    });
    return SessionData(token: token, user: user);
  }

  Future<String?> getToken() async {
    final session = await getSession();
    return session?.token;
  }

  Future<void> clearSession() async {
    final db = await database;
    await db.delete(tableSession);
  }

  Future<void> clearSessionAndLamaran() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(tableSession);
      await txn.delete(tableLamaran);
    });
  }

  // SETTINGS CRUD
  Future<void> saveSetting(String key, String value) async {
    final db = await database;
    await db.insert(
      tableSettings,
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query(
      tableSettings,
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value']?.toString();
  }

  Future<void> deleteSetting(String key) async {
    final db = await database;
    await db.delete(tableSettings, where: 'key = ?', whereArgs: [key]);
  }

  Future<void> saveDarkMode(bool isDark) async {
    await saveSetting(keyDarkMode, isDark ? '1' : '0');
  }

  Future<bool> getDarkMode() async {
    final value = await getSetting(keyDarkMode);
    return value == '1';
  }

  Future<void> saveLastSync(DateTime timestamp) async {
    await saveSetting(keyLastSync, timestamp.toIso8601String());
  }

  Future<DateTime?> getLastSync() async {
    final value = await getSetting(keyLastSync);
    if (value == null || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }

  // LOWONGAN CRUD
  Future<void> saveLowongan(Lowongan item) async {
    final db = await database;
    await db.insert(
      tableLowongan,
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> replaceAllLowongan(List<Lowongan> items) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(tableLowongan);
      final batch = txn.batch();
      for (final item in items) {
        batch.insert(
          tableLowongan,
          item.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<Lowongan>> getLowongan({String search = ''}) async {
    final db = await database;
    final keyword = search.trim();
    final List<Map<String, dynamic>> rows;
    if (keyword.isEmpty) {
      rows = await db.query(tableLowongan, orderBy: 'id DESC');
    } else {
      final like = '%$keyword%';
      rows = await db.query(
        tableLowongan,
        where: 'posisi LIKE ? OR perusahaan LIKE ? OR lokasi_kerja LIKE ?',
        whereArgs: [like, like, like],
        orderBy: 'id DESC',
      );
    }
    return rows.map(Lowongan.fromMap).toList();
  }

  Future<Lowongan?> getLowonganById(int id) async {
    final db = await database;
    final rows = await db.query(
      tableLowongan,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Lowongan.fromMap(rows.first);
  }

  Future<int> updateLowongan(Lowongan item) async {
    final db = await database;
    return db.update(
      tableLowongan,
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  Future<int> deleteLowongan(int id) async {
    final db = await database;
    return db.delete(tableLowongan, where: 'id = ?', whereArgs: [id]);
  }

  // LAMARAN CRUD
  Future<void> saveLamaran(Lamaran item) async {
    final db = await database;
    await db.insert(
      tableLamaran,
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> replaceAllLamaran(List<Lamaran> items) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(tableLamaran);
      final batch = txn.batch();
      for (final item in items) {
        batch.insert(
          tableLamaran,
          item.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<Lamaran>> getLamaran() async {
    final db = await database;
    final rows = await db.query(tableLamaran, orderBy: 'id DESC');
    return rows.map(Lamaran.fromMap).toList();
  }

  Future<Lamaran?> getLamaranById(int id) async {
    final db = await database;
    final rows = await db.query(
      tableLamaran,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Lamaran.fromMap(rows.first);
  }

  Future<int> updateLamaran(Lamaran item) async {
    final db = await database;
    return db.update(
      tableLamaran,
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  Future<int> deleteLamaran(int id) async {
    final db = await database;
    return db.delete(tableLamaran, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearLamaran() async {
    final db = await database;
    await db.delete(tableLamaran);
  }

  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}
