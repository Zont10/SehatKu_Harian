import '../database/database_helper.dart';
import '../models/workout_session.dart';
import '../services/firestore_sync_service.dart';

abstract class WorkoutLocalStore {
  Future<int> insertWorkoutSession(String userId, WorkoutSession session);

  Future<List<WorkoutSession>> getWorkoutSessions(String userId);
}

class SqliteWorkoutStore implements WorkoutLocalStore {
  SqliteWorkoutStore(this._database);

  final DatabaseHelper _database;

  @override
  Future<int> insertWorkoutSession(String userId, WorkoutSession session) =>
      _database.insertWorkoutSession(userId, session);

  @override
  Future<List<WorkoutSession>> getWorkoutSessions(String userId) =>
      _database.getWorkoutSessions(userId);
}

abstract class WorkoutRemoteStore {
  Future<void> syncWorkout(String userId, WorkoutSession session);

  Future<List<WorkoutSession>> fetchWorkouts(String userId);
}

class FirestoreWorkoutStore implements WorkoutRemoteStore {
  FirestoreWorkoutStore(this._service);

  final FirestoreSyncService _service;

  @override
  Future<void> syncWorkout(String userId, WorkoutSession session) =>
      _service.syncWorkout(userId, session);

  @override
  Future<List<WorkoutSession>> fetchWorkouts(String userId) =>
      _service.fetchWorkouts(userId);
}
