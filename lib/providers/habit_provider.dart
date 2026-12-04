import 'package:flutter/foundation.dart';

import '../database/database_helper.dart';
import '../models/habit.dart';

class HabitProvider extends ChangeNotifier {
  HabitProvider({DatabaseHelper? database})
    : _database = database ?? DatabaseHelper.instance;

  final DatabaseHelper _database;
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
      _habits = await _database.getHabits();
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
    await _database.insertHabit(
      Habit(
        name: name,
        target: target,
        unit: unit,
        progressDate: Habit.dateKey(),
      ),
    );
    await loadHabits();
  }

  Future<void> editHabit(Habit habit) async {
    await _database.updateHabit(habit);
    await loadHabits();
  }

  Future<void> removeHabit(int id) async {
    await _database.deleteHabit(id);
    await loadHabits();
  }

  Future<void> addProgress(int id, double amount) async {
    await _database.addProgress(id, amount);
    await loadHabits();
  }
}
