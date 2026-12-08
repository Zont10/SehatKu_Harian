import 'package:flutter/foundation.dart';

import '../database/database_helper.dart';
import '../models/daily_progress.dart';
import '../services/firestore_sync_service.dart';

class DailyProgressProvider extends ChangeNotifier {
  DailyProgressProvider({
    DatabaseHelper? database,
    FirestoreSyncService? syncService,
  }) : _database = database ?? DatabaseHelper.instance,
       _syncService = syncService ?? FirestoreSyncService();

  final DatabaseHelper _database;
  final FirestoreSyncService _syncService;

  DailyProgress _today = DailyProgress(date: DailyProgress.dateKey());
  List<DailyProgress> _history = [];
  String? _userId;
  bool _isLoading = false;
  bool _isSaving = false;
  Object? _error;

  DailyProgress get today => _today;
  List<DailyProgress> get history => List.unmodifiable(_history);
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  Object? get error => _error;

  Future<List<DailyProgress>> getRange(
    String userId, {
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    var rows = await _database.getDailyProgress(
      userId,
      startDate: DailyProgress.dateKey(startDate),
      endDate: DailyProgress.dateKey(endDate),
    );
    if (rows.isNotEmpty) return rows;

    final remoteRows = await _syncService.fetchDailyProgress(
      userId,
      startDate: DailyProgress.dateKey(startDate),
      endDate: DailyProgress.dateKey(endDate),
    );
    for (final item in remoteRows) {
      await _database.saveDailyProgress(userId, item);
    }
    if (remoteRows.isNotEmpty) {
      rows = await _database.getDailyProgress(
        userId,
        startDate: DailyProgress.dateKey(startDate),
        endDate: DailyProgress.dateKey(endDate),
      );
    }
    return rows;
  }

  Future<void> load(String userId) async {
    _userId = userId;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final currentDate = DateTime.now();
      final startDate = currentDate.subtract(const Duration(days: 6));
      var rows = await getRange(
        userId,
        startDate: startDate,
        endDate: currentDate,
      );
      final byDate = {for (final item in rows) item.date: item};
      _today =
          byDate[DailyProgress.dateKey()] ??
          DailyProgress(date: DailyProgress.dateKey());
      _history = [
        for (var index = 0; index < 7; index++)
          byDate[DailyProgress.dateKey(
                currentDate.subtract(Duration(days: index)),
              )] ??
              DailyProgress(
                date: DailyProgress.dateKey(
                  currentDate.subtract(Duration(days: index)),
                ),
              ),
      ];
    } catch (error) {
      _error = error;
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addWater(int amountMl) async {
    await _updateToday((progress) {
      return progress.copyWith(waterMl: progress.waterMl + amountMl);
    });
  }

  Future<void> addExercise(int amountMinutes) async {
    await _updateToday((progress) {
      return progress.copyWith(
        exerciseMinutes: progress.exerciseMinutes + amountMinutes,
      );
    });
  }

  Future<void> saveSleep({
    required int sleepMinutes,
    required String sleepStart,
    required String sleepEnd,
  }) async {
    await _updateToday(
      (progress) => progress.copyWith(
        sleepMinutes: sleepMinutes,
        sleepStart: sleepStart,
        sleepEnd: sleepEnd,
      ),
    );
  }

  Future<void> saveMood({required String mood, String? note}) async {
    final normalizedNote = note?.trim() ?? '';
    await _updateToday(
      (progress) => progress.copyWith(mood: mood, moodNote: normalizedNote),
    );
  }

  Future<void> _updateToday(
    DailyProgress Function(DailyProgress progress) update,
  ) async {
    final userId = _userId;
    if (userId == null) {
      throw StateError('Pengguna belum dimuat.');
    }

    _isSaving = true;
    _error = null;
    notifyListeners();
    try {
      _today = update(_today);
      await _database.saveDailyProgress(userId, _today);
      await _syncService.syncDailyProgress(userId, _today);
      await load(userId);
    } catch (error) {
      _error = error;
      rethrow;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
