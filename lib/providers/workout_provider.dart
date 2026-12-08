import 'package:flutter/foundation.dart';

import '../database/database_helper.dart';
import '../models/workout_session.dart';
import '../repositories/workout_store.dart';
import '../services/firestore_sync_service.dart';

class WorkoutProvider extends ChangeNotifier {
  WorkoutProvider({
    DatabaseHelper? database,
    WorkoutLocalStore? localStore,
    FirestoreSyncService? syncService,
    WorkoutRemoteStore? remoteStore,
  }) : _database =
           localStore ??
           SqliteWorkoutStore(database ?? DatabaseHelper.instance),
       _remote =
           remoteStore ??
           FirestoreWorkoutStore(syncService ?? FirestoreSyncService());

  final WorkoutLocalStore _database;
  final WorkoutRemoteStore _remote;
  List<WorkoutSession> _sessions = [];
  bool _isLoading = false;
  String? _userId;

  List<WorkoutSession> get sessions => List.unmodifiable(_sessions);
  bool get isLoading => _isLoading;

  Future<void> load(String userId) async {
    if (userId.trim().isEmpty) {
      throw ArgumentError.value(userId, 'userId', 'UID tidak boleh kosong.');
    }
    final userChanged = _userId != null && _userId != userId;
    _userId = userId;
    if (userChanged) _sessions = [];
    _isLoading = true;
    notifyListeners();
    try {
      var localSessions = await _database.getWorkoutSessions(userId);
      if (localSessions.isEmpty) {
        List<WorkoutSession> remoteSessions;
        try {
          remoteSessions = await _remote.fetchWorkouts(userId);
        } catch (_) {
          remoteSessions = const [];
        }
        for (final session in remoteSessions) {
          // ID SQLite bersifat lokal dan dapat bentrok dengan akun/perangkat
          // lain, jadi sesi hasil restore mendapat ID lokal baru.
          await _database.insertWorkoutSession(userId, session.withoutId());
        }
        if (remoteSessions.isNotEmpty) {
          localSessions = await _database.getWorkoutSessions(userId);
        }
      }
      _sessions = localSessions;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> save(String userId, WorkoutSession session) async {
    final id = await _database.insertWorkoutSession(userId, session);
    try {
      await _remote.syncWorkout(userId, session.copyWith(id: id));
    } catch (_) {
      // Data lokal tetap tersimpan dan dapat dipakai saat offline.
    }
    await load(userId);
  }
}
