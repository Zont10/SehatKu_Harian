import 'package:flutter/foundation.dart';

import '../database/database_helper.dart';
import '../models/habit.dart';
import '../repositories/habit_store.dart';
import '../services/firestore_sync_service.dart';

class HabitProvider extends ChangeNotifier {
  HabitProvider({
    DatabaseHelper? database,
    HabitLocalStore? localStore,
    FirestoreSyncService? syncService,
    HabitRemoteStore? remoteStore,
  }) : _database =
           localStore ?? SqliteHabitStore(database ?? DatabaseHelper.instance),
       _syncService =
           remoteStore ??
           FirestoreHabitStore(syncService ?? FirestoreSyncService());

  final HabitLocalStore _database;
  final HabitRemoteStore _syncService;
  List<Habit> _habits = [];
  String? _userId;
  bool _isLoading = false;
  Object? _error;

  List<Habit> get habits => List.unmodifiable(_habits);
  bool get isLoading => _isLoading;
  Object? get error => _error;

  Future<void> loadHabits(String userId) async {
    if (userId.trim().isEmpty) {
      throw ArgumentError.value(userId, 'userId', 'UID tidak boleh kosong.');
    }
    final userChanged = _userId != null && _userId != userId;
    _userId = userId;
    if (userChanged) _habits = [];
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await _database.claimLegacyHabits(userId);
      var localHabits = await _database.getHabits(userId);
      if (localHabits.isEmpty) {
        final remoteHabits = await _syncService.fetchHabits(userId);
        for (final habit in remoteHabits) {
          await _database.insertHabit(userId, habit.copyWith(userId: userId));
        }
        if (remoteHabits.isNotEmpty) {
          localHabits = await _database.getHabits(userId);
        }
      }
      _habits = localHabits;
    } catch (error) {
      _error = error;
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addHabit({
    required String name,
    required double target,
    required String unit,
  }) async {
    final userId = _requireUserId();
    final newHabit = Habit(
      userId: userId,
      name: name,
      target: target,
      unit: unit,
      progressDate: Habit.dateKey(),
    );
    final id = await _database.insertHabit(userId, newHabit);
    await _syncService.syncHabit(
      userId,
      Habit(
        id: id,
        userId: userId,
        name: newHabit.name,
        target: newHabit.target,
        unit: newHabit.unit,
        progress: newHabit.progress,
        progressDate: newHabit.progressDate,
      ),
    );
    await loadHabits(userId);
  }

  Future<void> editHabit(Habit habit) async {
    final userId = _requireUserId();
    await _database.updateHabit(userId, habit.copyWith(userId: userId));
    await _syncService.syncHabit(userId, habit.copyWith(userId: userId));
    await loadHabits(userId);
  }

  Future<void> removeHabit(int id) async {
    final userId = _requireUserId();
    await _database.deleteHabit(userId, id);
    await _syncService.deleteHabit(userId, id);
    await loadHabits(userId);
  }

  Future<void> addProgress(int id, double amount) async {
    final userId = _requireUserId();
    await _database.addProgress(userId, id, amount);
    await loadHabits(userId);
    for (final habit in _habits) {
      if (habit.id == id) {
        await _syncService.syncHabit(userId, habit);
        break;
      }
    }
  }

  String _requireUserId() {
    final userId = _userId;
    if (userId == null) {
      throw StateError('Pengguna belum dimuat.');
    }
    return userId;
  }
}
