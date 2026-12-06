import 'package:flutter/foundation.dart';

import '../database/database_helper.dart';
import '../models/workout_session.dart';

class WorkoutProvider extends ChangeNotifier {
  WorkoutProvider({DatabaseHelper? database})
    : _database = database ?? DatabaseHelper.instance;

  final DatabaseHelper _database;
  List<WorkoutSession> _sessions = [];
  bool _isLoading = false;

  List<WorkoutSession> get sessions => List.unmodifiable(_sessions);
  bool get isLoading => _isLoading;

  Future<void> load(String userId) async {
    _isLoading = true;
    notifyListeners();
    try {
      _sessions = await _database.getWorkoutSessions(userId);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> save(String userId, WorkoutSession session) async {
    await _database.insertWorkoutSession(userId, session);
    await load(userId);
  }
}
