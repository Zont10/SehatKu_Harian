import 'package:flutter/foundation.dart';

import '../database/database_helper.dart';
import '../models/food_log.dart';
import '../services/firestore_sync_service.dart';

class FoodLogProvider extends ChangeNotifier {
  FoodLogProvider({DatabaseHelper? database, FirestoreSyncService? syncService})
    : _database = database ?? DatabaseHelper.instance,
      _syncService = syncService ?? FirestoreSyncService();

  final DatabaseHelper _database;
  final FirestoreSyncService _syncService;
  List<FoodLog> _logs = [];
  bool _isLoading = false;

  List<FoodLog> get logs => List.unmodifiable(_logs);
  bool get isLoading => _isLoading;

  double get totalCalories =>
      _logs.fold(0, (sum, item) => sum + item.caloriesKcal);
  double get totalCarbohydrates =>
      _logs.fold(0, (sum, item) => sum + item.carbohydratesG);
  double get totalProtein => _logs.fold(0, (sum, item) => sum + item.proteinG);
  double get totalFat => _logs.fold(0, (sum, item) => sum + item.fatG);

  Future<void> load(String uid) async {
    _isLoading = true;
    notifyListeners();
    try {
      _logs = await _database.getFoodLogs(uid, _dateKey());
      if (_logs.isEmpty) {
        final remoteLogs = await _syncService.fetchFoodLogs(uid);
        for (final log in remoteLogs.where(
          (item) => _dateKey(item.loggedAt) == _dateKey(),
        )) {
          await _database.insertFoodLog(uid, log);
        }
        if (remoteLogs.isNotEmpty) {
          _logs = await _database.getFoodLogs(uid, _dateKey());
        }
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> add(String uid, FoodLog log) async {
    final id = await _database.insertFoodLog(uid, log);
    await _syncService.syncFoodLog(uid, log.copyWith(id: id));
    await load(uid);
  }

  Future<void> remove(String uid, FoodLog log) async {
    if (log.id == null) return;
    await _database.deleteFoodLog(log.id!);
    await _syncService.deleteFoodLog(uid, log.id!);
    await load(uid);
  }

  Future<List<FoodLog>> getRange(
    String uid, {
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final localLogs = await _database.getFoodLogsRange(
      uid,
      startDate: _dateKey(startDate),
      endDate: _dateKey(endDate),
    );
    if (localLogs.isNotEmpty) return localLogs;

    try {
      final remoteLogs = await _syncService.fetchFoodLogs(uid);
      return remoteLogs
          .where(
            (log) =>
                _dateKey(log.loggedAt).compareTo(_dateKey(startDate)) >= 0 &&
                _dateKey(log.loggedAt).compareTo(_dateKey(endDate)) <= 0,
          )
          .toList();
    } catch (_) {
      return const [];
    }
  }

  String _dateKey([DateTime? date]) {
    final value = date ?? DateTime.now();
    return '${value.year.toString().padLeft(4, '0')}-'
        '${value.month.toString().padLeft(2, '0')}-'
        '${value.day.toString().padLeft(2, '0')}';
  }
}
