import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../models/daily_progress.dart';
import '../models/food_log.dart';
import '../models/habit.dart';
import '../models/habit_progress.dart';
import '../models/nutrition_check.dart';
import '../models/workout_session.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();
  static const _databaseName = 'sehatku_harian.db';
  static const _tableName = 'habits';
  static const _habitProgressTable = 'habit_progress';
  static const _dailyProgressTable = 'daily_progress';
  static const _workoutTable = 'workout_sessions';
  static const _foodLogTable = 'food_logs';
  static const _nutritionCheckTable = 'nutrition_checks';
  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    final databasePath = await getDatabasesPath();
    _database = await openDatabase(
      path.join(databasePath, _databaseName),
      version: 10,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id TEXT NOT NULL,
            name TEXT NOT NULL,
            target REAL NOT NULL,
            unit TEXT NOT NULL,
            progress REAL NOT NULL DEFAULT 0,
            progress_date TEXT NOT NULL,
            preset_key TEXT
          )
        ''');
        await _createHabitProgressTable(db);
        await _createDailyProgressTable(db);
        await _createWorkoutTable(db);
        await _createFoodLogTable(db);
        await _createNutritionCheckTable(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createDailyProgressTable(db);
        }
        if (oldVersion < 3) {
          await _createWorkoutTable(db);
        }
        if (oldVersion < 4) {
          await _createFoodLogTable(db);
        }
        if (oldVersion < 5) {
          await _createNutritionCheckTable(db);
        }
        if (oldVersion < 6) {
          await db.execute('ALTER TABLE $_tableName ADD COLUMN user_id TEXT');
        }
        if (oldVersion >= 5 && oldVersion < 7) {
          await db.execute(
            'ALTER TABLE $_nutritionCheckTable ADD COLUMN remote_id TEXT',
          );
        }
        if (oldVersion >= 2 && oldVersion < 8) {
          await db.execute(
            'ALTER TABLE $_dailyProgressTable ADD COLUMN mood TEXT',
          );
          await db.execute(
            'ALTER TABLE $_dailyProgressTable ADD COLUMN mood_note TEXT',
          );
        }
        if (oldVersion < 9) {
          await _createHabitProgressTable(db);
        }
        if (oldVersion < 10) {
          await db.execute(
            'ALTER TABLE $_tableName ADD COLUMN preset_key TEXT',
          );
        }
      },
    );
    return _database!;
  }

  Future<void> claimLegacyHabits(String userId) async {
    final db = await database;
    await db.update(_tableName, {'user_id': userId}, where: 'user_id IS NULL');
  }

  Future<List<Habit>> getHabits(String userId) async {
    final db = await database;
    final rows = await db.query(
      _tableName,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'id DESC',
    );
    return rows.map(Habit.fromMap).toList();
  }

  Future<int> insertHabit(String userId, Habit habit) async {
    final db = await database;
    return db.insert(_tableName, {
      'user_id': userId,
      ...habit.toMap()..remove('user_id'),
    });
  }

  Future<int> updateHabit(String userId, Habit habit) async {
    final id = habit.id;
    if (id == null) throw ArgumentError('Habit harus memiliki ID.');

    final db = await database;
    return db.update(
      _tableName,
      habit.toMap(),
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );
  }

  Future<int> deleteHabit(String userId, int id) async {
    final db = await database;
    return db.transaction((transaction) async {
      await transaction.delete(
        _habitProgressTable,
        where: 'habit_id = ? AND user_id = ?',
        whereArgs: [id, userId],
      );
      return transaction.delete(
        _tableName,
        where: 'id = ? AND user_id = ?',
        whereArgs: [id, userId],
      );
    });
  }

  Future<void> addProgress(String userId, int id, double amount) async {
    final db = await database;
    await db.transaction((transaction) async {
      final rows = await transaction.query(
        _tableName,
        columns: ['progress', 'progress_date'],
        where: 'id = ? AND user_id = ?',
        whereArgs: [id, userId],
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
        where: 'id = ? AND user_id = ?',
        whereArgs: [id, userId],
      );
      await transaction.insert(_habitProgressTable, {
        'user_id': userId,
        'habit_id': id,
        'date': today,
        'progress': currentProgress + amount,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  Future<List<HabitProgress>> getHabitProgress(
    String userId, {
    required String startDate,
    required String endDate,
  }) async {
    final db = await database;
    final rows = await db.query(
      _habitProgressTable,
      where: 'user_id = ? AND date >= ? AND date <= ?',
      whereArgs: [userId, startDate, endDate],
      orderBy: 'date DESC',
    );
    return rows.map(HabitProgress.fromMap).toList();
  }

  Future<void> saveHabitProgress(String userId, HabitProgress progress) async {
    final db = await database;
    await db.insert(_habitProgressTable, {
      'user_id': userId,
      ...progress.toMap(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<DailyProgress>> getDailyProgress(
    String userId, {
    required String startDate,
    required String endDate,
  }) async {
    final db = await database;
    final rows = await db.query(
      _dailyProgressTable,
      where: 'user_id = ? AND date >= ? AND date <= ?',
      whereArgs: [userId, startDate, endDate],
      orderBy: 'date DESC',
    );
    return rows.map(DailyProgress.fromMap).toList();
  }

  Future<void> saveDailyProgress(String userId, DailyProgress progress) async {
    final db = await database;
    await db.insert(_dailyProgressTable, {
      'user_id': userId,
      ...progress.toMap(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> _createDailyProgressTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_dailyProgressTable (
        user_id TEXT NOT NULL,
        date TEXT NOT NULL,
        water_ml INTEGER NOT NULL DEFAULT 0,
        exercise_minutes INTEGER NOT NULL DEFAULT 0,
        sleep_minutes INTEGER NOT NULL DEFAULT 0,
        sleep_start TEXT,
        sleep_end TEXT,
        mood TEXT,
        mood_note TEXT,
        PRIMARY KEY (user_id, date)
      )
    ''');
  }

  Future<void> _createHabitProgressTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_habitProgressTable (
        user_id TEXT NOT NULL,
        habit_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        progress REAL NOT NULL DEFAULT 0,
        PRIMARY KEY (user_id, habit_id, date)
      )
    ''');
  }

  Future<int> insertWorkoutSession(
    String userId,
    WorkoutSession session,
  ) async {
    final db = await database;
    return db.insert(_workoutTable, {'user_id': userId, ...session.toMap()});
  }

  Future<List<WorkoutSession>> getWorkoutSessions(String userId) async {
    final db = await database;
    final rows = await db.query(
      _workoutTable,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'completed_at DESC',
    );
    return rows.map(WorkoutSession.fromMap).toList();
  }

  Future<void> _createWorkoutTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_workoutTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL,
        activity_name TEXT NOT NULL,
        category TEXT NOT NULL,
        intensity TEXT NOT NULL,
        duration_seconds INTEGER NOT NULL,
        calories_kcal INTEGER NOT NULL,
        started_at TEXT NOT NULL,
        completed_at TEXT NOT NULL
      )
    ''');
  }

  Future<int> insertFoodLog(String userId, FoodLog log) async {
    final db = await database;
    return db.insert(_foodLogTable, {'user_id': userId, ...log.toMap()});
  }

  Future<List<FoodLog>> getFoodLogs(String userId, String date) async {
    final db = await database;
    final rows = await db.query(
      _foodLogTable,
      where: 'user_id = ? AND substr(logged_at, 1, 10) = ?',
      whereArgs: [userId, date],
      orderBy: 'logged_at ASC',
    );
    return rows.map(FoodLog.fromMap).toList();
  }

  Future<List<FoodLog>> getFoodLogsRange(
    String userId, {
    required String startDate,
    required String endDate,
  }) async {
    final db = await database;
    final rows = await db.query(
      _foodLogTable,
      where:
          'user_id = ? AND substr(logged_at, 1, 10) >= ? '
          'AND substr(logged_at, 1, 10) <= ?',
      whereArgs: [userId, startDate, endDate],
      orderBy: 'logged_at ASC',
    );
    return rows.map(FoodLog.fromMap).toList();
  }

  Future<int> deleteFoodLog(int id) async {
    final db = await database;
    return db.delete(_foodLogTable, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> _createFoodLogTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_foodLogTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL,
        name TEXT NOT NULL,
        source TEXT NOT NULL,
        meal_type TEXT NOT NULL,
        grams REAL NOT NULL,
        calories_kcal REAL NOT NULL,
        carbohydrates_g REAL NOT NULL,
        protein_g REAL NOT NULL,
        fat_g REAL NOT NULL,
        logged_at TEXT NOT NULL
      )
    ''');
  }

  Future<int> insertNutritionCheck(String userId, NutritionCheck check) async {
    final db = await database;
    return db.insert(_nutritionCheckTable, {
      'user_id': userId,
      ...check.toMap(),
    });
  }

  Future<List<NutritionCheck>> getNutritionChecks(String userId) async {
    final db = await database;
    final rows = await db.query(
      _nutritionCheckTable,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'checked_at DESC',
    );
    return rows.map(NutritionCheck.fromMap).toList();
  }

  Future<int> deleteNutritionCheck(String userId, int id) async {
    final db = await database;
    return db.delete(
      _nutritionCheckTable,
      where: 'user_id = ? AND id = ?',
      whereArgs: [userId, id],
    );
  }

  Future<void> _createNutritionCheckTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_nutritionCheckTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL,
        name TEXT NOT NULL,
        source TEXT NOT NULL,
        grams REAL NOT NULL,
        calories_kcal REAL NOT NULL,
        carbohydrates_g REAL NOT NULL,
        protein_g REAL NOT NULL,
        fat_g REAL NOT NULL,
        checked_at TEXT NOT NULL,
        remote_id TEXT
      )
    ''');
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
