import 'dart:convert';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// 本地 SQLite。所有数据只存在设备上，不上传任何服务器。
/// v3 起每条记录带 userId，包裹数据按本地账号隔离。
class DatabaseHelper {
  DatabaseHelper._();
  static final instance = DatabaseHelper._();

  static const String table = 'parcels';
  static const int schemaVersion = 3;

  /// 升级前的旧记录暂存在此归属下，首次登录后自动认领。
  static const String legacyUserId = 'legacy';

  Database? _database;

  /// 启动时预建库，避免首屏查询卡顿。
  Future<void> initForPreload() async {
    await database;
  }

  Future<Database> get database async {
    final db = _database;
    if (db != null) return db;
    _database = await _open();
    return _database!;
  }

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    final path = join(dir, 'biewangna.db');
    return openDatabase(
      path,
      version: schemaVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $table (
            id TEXT PRIMARY KEY,
            userId TEXT NOT NULL DEFAULT '',
            number TEXT NOT NULL,
            company TEXT NOT NULL,
            companyCode TEXT NOT NULL,
            identifierType TEXT NOT NULL DEFAULT 'tracking',
            pickupCode TEXT,
            pickupLocation TEXT,
            dedupKey TEXT NOT NULL DEFAULT '',
            status TEXT NOT NULL,
            description TEXT NOT NULL,
            updatedAt INTEGER NOT NULL,
            createdAt INTEGER NOT NULL,
            events TEXT NOT NULL,
            archived INTEGER NOT NULL DEFAULT 0,
            rawSms TEXT NOT NULL DEFAULT ''
          )
        ''');
        await db.execute('CREATE INDEX idx_parcels_user ON $table(userId)');
        await db.execute('CREATE INDEX idx_parcels_number ON $table(number)');
        await db.execute('CREATE INDEX idx_parcels_dedup ON $table(dedupKey)');
        await db.execute('CREATE INDEX idx_parcels_archived ON $table(archived)');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute("ALTER TABLE $table ADD COLUMN identifierType TEXT NOT NULL DEFAULT 'tracking'");
          await db.execute('ALTER TABLE $table ADD COLUMN pickupCode TEXT');
          await db.execute('ALTER TABLE $table ADD COLUMN pickupLocation TEXT');
          await db.execute("ALTER TABLE $table ADD COLUMN dedupKey TEXT NOT NULL DEFAULT ''");
          await db.execute("UPDATE $table SET dedupKey = 'T:' || number WHERE dedupKey = ''");
          await db.execute('CREATE INDEX idx_parcels_dedup ON $table(dedupKey)');
        }
        if (oldVersion < 3) {
          await db.execute(
            "ALTER TABLE $table ADD COLUMN userId TEXT NOT NULL DEFAULT '$legacyUserId'",
          );
          await db.execute('CREATE INDEX idx_parcels_user ON $table(userId)');
        }
      },
    );
  }

  /// 把升级前的旧数据归属到首次登录的账号，避免历史包裹丢失。
  Future<int> claimLegacy(String userId) async {
    final db = await database;
    return db.update(
      table,
      {'userId': userId},
      where: 'userId = ?',
      whereArgs: [legacyUserId],
    );
  }

  Future<List<Parcel>> getAll({
    required String userId,
    bool includeArchived = false,
  }) async {
    final db = await database;
    final rows = await db.query(
      table,
      where: includeArchived ? 'userId = ?' : 'userId = ? AND archived = 0',
      whereArgs: [userId],
      orderBy: 'updatedAt DESC',
    );
    return rows.map((row) => _decode(row)).toList();
  }

  /// 按解析引擎给出的稳定键去重：运单号 / 取件码 / 短信指纹。
  Future<Parcel?> findByDedupKey(String dedupKey, {required String userId}) async {
    final db = await database;
    final rows = await db.query(
      table,
      where: 'userId = ? AND dedupKey = ?',
      whereArgs: [userId, dedupKey],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _decode(rows.first);
  }

  Future<Parcel?> findByNumber(String number, {required String userId}) async {
    final db = await database;
    final rows = await db.query(
      table,
      where: 'userId = ? AND number = ?',
      whereArgs: [userId, number],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _decode(rows.first);
  }

  Future<void> upsert(Parcel parcel, {required String userId}) async {
    final db = await database;
    final map = parcel.toMap();
    map['userId'] = userId;
    map['events'] = jsonEncode(
      parcel.events.map((e) => e.toMap()).toList(),
    );
    await db.insert(
      table,
      map,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// 签收归档：只改 App 数据库，不触碰手机短信。
  Future<void> archive(
    String id, {
    required DateTime now,
    required String userId,
  }) async {
    final db = await database;
    final rows = await db.query(
      table,
      where: 'id = ? AND userId = ?',
      whereArgs: [id, userId],
      limit: 1,
    );
    if (rows.isEmpty) return;
    final parcel = _decode(rows.first);
    final events = [
      TrackingEvent(
        title: '已签收',
        detail: '包裹已完成签收，记录已归档',
        time: _shortTime(now),
      ),
      ...parcel.events,
    ];
    final map = parcel.copyWith(
      status: ParcelStatus.signed,
      archived: true,
      description: '您的快件已签收，记录已归档',
      updatedAt: now,
      events: events,
    ).toMap();
    map['userId'] = userId;
    map['events'] = jsonEncode(events.map((e) => e.toMap()).toList());
    await db.update(table, map, where: 'id = ? AND userId = ?', whereArgs: [id, userId]);
  }

  /// 清空已归档记录（仅本地库、仅当前账号）。
  Future<int> clearArchived({required String userId}) async {
    final db = await database;
    return db.delete(
      table,
      where: 'archived = 1 AND userId = ?',
      whereArgs: [userId],
    );
  }

  Future<int> countAll({required String userId}) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM $table WHERE userId = ?',
      [userId],
    );
    return result.first['c'] as int? ?? 0;
  }

  Parcel _decode(Map<String, dynamic> row) {
    final map = Map<String, dynamic>.from(row);
    final raw = map['events'] as String? ?? '[]';
    try {
      final decoded = jsonDecode(raw) as List;
      map['events'] = decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      map['events'] = <dynamic>[];
    }
    return Parcel.fromMap(map);
  }

  String _shortTime(DateTime dt) =>
      '${dt.month}月${dt.day}日 ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
}
