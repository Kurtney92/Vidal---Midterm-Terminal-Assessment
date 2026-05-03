import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/task.dart';

class DBHelper {
  DBHelper._();

  static final DBHelper instance = DBHelper._();

  static const _dbName = 'strm.db';
  static const _dbVersion = 2;

  static const tasksTable = 'tasks';

  Database? _db;

  Future<Database> get database async {
    final existing = _db;
    if (existing != null) return existing;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);

    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
CREATE TABLE $tasksTable (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  userId TEXT,
  title TEXT,
  description TEXT,
  isSynced INTEGER
)
''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE $tasksTable ADD COLUMN userId TEXT');
        }
      },
    );
  }

  Future<int> insertTask(Task task) async {
    try {
      final db = await database;
      return await db.insert(tasksTable, task.toMap());
    } catch (e) {
      rethrow;
    }
  }

  Future<List<Task>> getAllTasks({required String userId}) async {
    try {
      final db = await database;
      final rows = await db.query(
        tasksTable,
        where: 'userId = ?',
        whereArgs: [userId],
        orderBy: 'id DESC',
      );
      return rows.map(Task.fromMap).toList();
    } catch (e) {
      rethrow;
    }
  }

  Future<List<Task>> getUnsyncedTasks({required String userId}) async {
    try {
      final db = await database;
      final rows = await db.query(
        tasksTable,
        where: 'isSynced = ? AND userId = ?',
        whereArgs: [0, userId],
      );
      return rows.map(Task.fromMap).toList();
    } catch (e) {
      rethrow;
    }
  }

  Future<int> markTaskSynced(int id) async {
    try {
      final db = await database;
      return await db.update(tasksTable, {'isSynced': 1}, where: 'id = ?', whereArgs: [id]);
    } catch (e) {
      rethrow;
    }
  }
}
