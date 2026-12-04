import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../models/habit.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();
  static const _databaseName = 'sehatku_harian.db';
  static const _tableName = 'habits';
  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    final databasePath = await getDatabasesPath();
    _database = await openDatabase(
      path.join(databasePath, _databaseName),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            target REAL NOT NULL,
            unit TEXT NOT NULL,
            progress REAL NOT NULL DEFAULT 0,
            progress_date TEXT NOT NULL
          )
        ''');
      },
    );
    return _database!;
  }

  Future<List<Habit>> getHabits() async {
    final db = await database;
    final rows = await db.query(_tableName, orderBy: 'id DESC');
    return rows.map(Habit.fromMap).toList();
  }

  Future<int> insertHabit(Habit habit) async {
    final db = await database;
    return db.insert(_tableName, habit.toMap());
  }

  Future<int> updateHabit(Habit habit) async {
    final id = habit.id;
    if (id == null) throw ArgumentError('Habit harus memiliki ID.');

    final db = await database;
    return db.update(
      _tableName,
      habit.toMap(),
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteHabit(int id) async {
    final db = await database;
    return db.delete(_tableName, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> addProgress(int id, double amount) async {
    final db = await database;
    await db.transaction((transaction) async {
      final rows = await transaction.query(
        _tableName,
        columns: ['progress', 'progress_date'],
        where: 'id = ?',
        whereArgs: [id],
      );
      if (rows.isEmpty) throw StateError('Target kebiasaan tidak ditemukan.');

      final today = Habit.dateKey();
      final current = rows.first;
      final currentProgress = current['progress_date'] == today
          ? (current['progress'] as num).toDouble()
          : 0.0;
      await transaction.update(
        _tableName,
        {'progress': currentProgress + amount, 'progress_date': today},
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
