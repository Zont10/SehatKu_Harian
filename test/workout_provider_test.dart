import 'package:flutter_test/flutter_test.dart';
import 'package:sehatku_harian/models/workout_session.dart';
import 'package:sehatku_harian/providers/workout_provider.dart';
import 'package:sehatku_harian/repositories/workout_store.dart';

void main() {
  test(
    'loads remote workouts into local storage when SQLite is empty',
    () async {
      final localStore = InMemoryWorkoutStore();
      final remoteStore = FakeWorkoutRemoteStore(
        workoutsByUser: {
          'user-b': [_workout(id: 42)],
        },
      );
      final provider = WorkoutProvider(
        localStore: localStore,
        remoteStore: remoteStore,
      );

      await provider.load('user-b');

      expect(provider.sessions, hasLength(1));
      expect(provider.sessions.single.activityName, 'Lari');
      expect(provider.sessions.single.id, isNot(42));
      expect(localStore.userIds, {'user-b'});
      expect(remoteStore.fetchedUserIds, ['user-b']);
    },
  );

  test('keeps saving workouts locally when Firestore is unavailable', () async {
    final localStore = InMemoryWorkoutStore();
    final remoteStore = FakeWorkoutRemoteStore(throwOnSync: true);
    final provider = WorkoutProvider(
      localStore: localStore,
      remoteStore: remoteStore,
    );
    final session = _workout();

    await provider.save('user-a', session);

    expect(provider.sessions, hasLength(1));
    expect(provider.sessions.single.activityName, 'Lari');
    expect(localStore.userIds, {'user-a'});
    expect(remoteStore.syncedUserIds, ['user-a']);
  });
}

WorkoutSession _workout({int? id}) => WorkoutSession(
  id: id,
  activityName: 'Lari',
  category: WorkoutCategory.outdoor,
  intensity: WorkoutIntensity.moderate,
  durationSeconds: 1_800,
  caloriesKcal: 180,
  startedAt: DateTime(2026, 1, 1, 6),
  completedAt: DateTime(2026, 1, 1, 6, 30),
);

class InMemoryWorkoutStore implements WorkoutLocalStore {
  final Map<String, List<WorkoutSession>> _sessionsByUser = {};
  int _nextId = 1;

  @override
  Future<int> insertWorkoutSession(
    String userId,
    WorkoutSession session,
  ) async {
    final id = session.id ?? _nextId++;
    (_sessionsByUser[userId] ??= []).add(session.copyWith(id: id));
    return id;
  }

  @override
  Future<List<WorkoutSession>> getWorkoutSessions(String userId) async =>
      List<WorkoutSession>.from(_sessionsByUser[userId] ?? const []);

  Set<String> get userIds => _sessionsByUser.keys.toSet();
}

class FakeWorkoutRemoteStore implements WorkoutRemoteStore {
  FakeWorkoutRemoteStore({
    this.workoutsByUser = const {},
    this.throwOnSync = false,
  });

  final Map<String, List<WorkoutSession>> workoutsByUser;
  final bool throwOnSync;
  final List<String> fetchedUserIds = [];
  final List<String> syncedUserIds = [];

  @override
  Future<List<WorkoutSession>> fetchWorkouts(String userId) async {
    fetchedUserIds.add(userId);
    return List<WorkoutSession>.from(workoutsByUser[userId] ?? const []);
  }

  @override
  Future<void> syncWorkout(String userId, WorkoutSession session) async {
    syncedUserIds.add(userId);
    if (throwOnSync) throw StateError('offline');
  }
}
