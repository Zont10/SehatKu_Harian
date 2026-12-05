import 'package:flutter/foundation.dart';

import '../database/database_helper.dart';
import '../models/habit.dart';
import '../services/firestore_sync_service.dart';

class HabitProvider extends ChangeNotifier {
  HabitProvider({
    DatabaseHelper? database,
    FirestoreSyncService? syncService,
  }) : _database = database ?? DatabaseHelper.instance,
       _syncService = syncService ?? FirestoreSyncService();

  final DatabaseHelper _database;
  final FirestoreSyncService _syncService;
  List<Habit> _habits = [];
  bool _isLoading = false;
  Object? _error;

  List<Habit> get habits => List.unmodifiable(_habits);
  bool get isLoading => _isLoading;
  Object? get error => _error;

  Future<void> loadHabits() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      var localHabits = await _database.getHabits();
      if (localHabits.isEmpty) {
        final remoteHabits = await _syncService.fetchHabits();
        for (final habit in remoteHabits) {
          await _database.insertHabit(habit);
        }
        if (remoteHabits.isNotEmpty) {
          localHabits = await _database.getHabits();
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
    final newHabit = Habit(
      name: name,
      target: target,
      unit: unit,
      progressDate: Habit.dateKey(),
    );
    final id = await _database.insertHabit(newHabit);
    await _syncService.syncHabit(
      Habit(
        id: id,
        name: newHabit.name,
        target: newHabit.target,
        unit: newHabit.unit,
        progress: newHabit.progress,
        progressDate: newHabit.progressDate,
      ),
    );
    await loadHabits();
  }

  Future<void> editHabit(Habit habit) async {
    await _database.updateHabit(habit);
    await _syncService.syncHabit(habit);
    await loadHabits();
  }

  Future<void> removeHabit(int id) async {
    await _database.deleteHabit(id);
    await _syncService.deleteHabit(id);
    await loadHabits();
  }

  Future<void> addProgress(int id, double amount) async {
    await _database.addProgress(id, amount);
    await loadHabits();
    for (final habit in _habits) {
      if (habit.id == id) {
        await _syncService.syncHabit(habit);
        break;
      }
    }
  }
}
