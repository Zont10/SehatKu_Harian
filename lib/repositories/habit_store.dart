import '../database/database_helper.dart';
import '../models/habit.dart';
import '../models/habit_progress.dart';
import '../services/firestore_sync_service.dart';

abstract class HabitLocalStore {
  Future<void> claimLegacyHabits(String userId);

  Future<List<Habit>> getHabits(String userId);

  Future<int> insertHabit(String userId, Habit habit);

  Future<int> updateHabit(String userId, Habit habit);

  Future<int> deleteHabit(String userId, int id);

  Future<void> addProgress(String userId, int id, double amount);
}

abstract class HabitHistoryStore {
  Future<List<HabitProgress>> getHabitProgress(
    String userId, {
    required String startDate,
    required String endDate,
  });

  Future<void> saveHabitProgress(String userId, HabitProgress progress);
}

abstract class HabitHistoryRemoteStore {
  Future<void> syncHabitProgress(String userId, HabitProgress progress);

  Future<List<HabitProgress>> fetchHabitProgress(
    String userId, {
    required String startDate,
    required String endDate,
  });
}

class SqliteHabitStore implements HabitLocalStore, HabitHistoryStore {
  SqliteHabitStore(this._database);

  final DatabaseHelper _database;

  @override
  Future<void> claimLegacyHabits(String userId) =>
      _database.claimLegacyHabits(userId);

  @override
  Future<List<Habit>> getHabits(String userId) => _database.getHabits(userId);

  @override
  Future<int> insertHabit(String userId, Habit habit) =>
      _database.insertHabit(userId, habit);

  @override
  Future<int> updateHabit(String userId, Habit habit) =>
      _database.updateHabit(userId, habit);

  @override
  Future<int> deleteHabit(String userId, int id) =>
      _database.deleteHabit(userId, id);

  @override
  Future<void> addProgress(String userId, int id, double amount) =>
      _database.addProgress(userId, id, amount);

  @override
  Future<List<HabitProgress>> getHabitProgress(
    String userId, {
    required String startDate,
    required String endDate,
  }) => _database.getHabitProgress(
    userId,
    startDate: startDate,
    endDate: endDate,
  );

  @override
  Future<void> saveHabitProgress(String userId, HabitProgress progress) =>
      _database.saveHabitProgress(userId, progress);
}

abstract class HabitRemoteStore {
  Future<List<Habit>> fetchHabits(String userId);

  Future<void> syncHabit(String userId, Habit habit);

  Future<void> deleteHabit(String userId, int id);
}

class FirestoreHabitStore implements HabitRemoteStore, HabitHistoryRemoteStore {
  FirestoreHabitStore(this._service);

  final FirestoreSyncService _service;

  @override
  Future<List<Habit>> fetchHabits(String userId) =>
      _service.fetchHabits(userId);

  @override
  Future<void> syncHabit(String userId, Habit habit) =>
      _service.syncHabit(userId, habit);

  @override
  Future<void> deleteHabit(String userId, int id) =>
      _service.deleteHabit(userId, id);

  @override
  Future<void> syncHabitProgress(String userId, HabitProgress progress) =>
      _service.syncHabitProgress(userId, progress);

  @override
  Future<List<HabitProgress>> fetchHabitProgress(
    String userId, {
    required String startDate,
    required String endDate,
  }) => _service.fetchHabitProgress(
    userId,
    startDate: startDate,
    endDate: endDate,
  );
}
