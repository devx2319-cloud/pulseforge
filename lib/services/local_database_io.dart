import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'local_database_types.dart';

LocalDatabase createLocalDatabase() => SqliteLocalDatabase();

class SqliteLocalDatabase implements LocalDatabase {
  Database? _db;

  @override
  String get engineName => 'SQLite (pulseforge.db)';

  @override
  Future<void> open() async {
    if (_db != null) return;
    final dir = await getDatabasesPath();
    final dbPath = p.join(dir, 'pulseforge.db');
    _db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE app_state (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE daily_steps_log (
            date_key TEXT PRIMARY KEY,
            steps INTEGER NOT NULL,
            distance_km REAL NOT NULL,
            calories_burned INTEGER NOT NULL,
            active_min INTEGER NOT NULL,
            source TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE activity_events (
            id TEXT PRIMARY KEY,
            date_key TEXT NOT NULL,
            event_type TEXT NOT NULL,
            summary TEXT NOT NULL,
            value_num REAL NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_activity_date ON activity_events(date_key DESC)',
        );
      },
    );
  }

  Database get _database {
    final db = _db;
    if (db == null) {
      throw StateError('SqliteLocalDatabase.open() must be called first');
    }
    return db;
  }

  @override
  Future<String?> readSnapshot(String key) async {
    final rows = await _database.query(
      'app_state',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  @override
  Future<void> writeSnapshot(String key, String jsonValue) async {
    await _database.insert(
      'app_state',
      {
        'key': key,
        'value': jsonValue,
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> upsertDailySteps(DailyStepsRecord record) async {
    await _database.insert(
      'daily_steps_log',
      record.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<List<DailyStepsRecord>> fetchStepHistory({int limit = 30}) async {
    final rows = await _database.query(
      'daily_steps_log',
      orderBy: 'date_key DESC',
      limit: limit,
    );
    return rows.map((r) => DailyStepsRecord.fromMap(r)).toList();
  }

  @override
  Future<void> insertActivityEvent(ActivityEventRecord event) async {
    await _database.insert(
      'activity_events',
      event.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<List<ActivityEventRecord>> fetchRecentEvents({int limit = 25}) async {
    final rows = await _database.query(
      'activity_events',
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map((r) => ActivityEventRecord.fromMap(r)).toList();
  }

  @override
  Future<Map<String, int>> tableRowCounts() async {
    final stepsCount = Sqflite.firstIntValue(
          await _database.rawQuery('SELECT COUNT(*) FROM daily_steps_log'),
        ) ??
        0;
    final eventsCount = Sqflite.firstIntValue(
          await _database.rawQuery('SELECT COUNT(*) FROM activity_events'),
        ) ??
        0;
    final stateCount = Sqflite.firstIntValue(
          await _database.rawQuery('SELECT COUNT(*) FROM app_state'),
        ) ??
        0;
    return {
      'daily_steps_log': stepsCount,
      'activity_events': eventsCount,
      'app_state': stateCount,
    };
  }

  @override
  Future<void> clearAll() async {
    await _database.delete('app_state');
    await _database.delete('daily_steps_log');
    await _database.delete('activity_events');
  }
}
