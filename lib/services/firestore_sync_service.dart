import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/daily_progress.dart';
import '../models/food_log.dart';
import '../models/habit.dart';
import '../models/habit_progress.dart';
import '../models/nutrition_check.dart';
import '../models/workout_session.dart';

/// Layanan sinkronisasi data utama (`habits` dan `daily_progress`) ke Cloud Firestore.
///
/// Bekerja bersama SQLite lokal sebagai cache: setiap operasi tetap aman bila
/// perangkat sedang offline atau pengguna belum login.
class FirestoreSyncService {
  FirebaseFirestore? get _firestore {
    try {
      return FirebaseFirestore.instance;
    } catch (_) {
      return null;
    }
  }

  Future<void> syncHabit(String userId, Habit habit) async {
    final firestore = _firestore;
    if (userId.isEmpty || firestore == null || habit.id == null) return;

    try {
      await firestore
          .collection('users')
          .doc(userId)
          .collection('habits')
          .doc(habit.id.toString())
          .set({
            ...habit.toMap(),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (_) {
      // Tetap lanjut memakai cache SQLite lokal saat offline/gagal sinkron.
    }
  }

  Future<void> deleteHabit(String userId, int id) async {
    final firestore = _firestore;
    if (userId.isEmpty || firestore == null) return;

    try {
      await firestore
          .collection('users')
          .doc(userId)
          .collection('habits')
          .doc(id.toString())
          .delete();
    } catch (_) {
      // Tetap lanjut memakai cache SQLite lokal saat offline/gagal sinkron.
    }
  }

  Future<List<Habit>> fetchHabits(String userId) async {
    final firestore = _firestore;
    if (userId.isEmpty || firestore == null) return const [];

    try {
      final snapshot = await firestore
          .collection('users')
          .doc(userId)
          .collection('habits')
          .get();
      return snapshot.docs.map((doc) => Habit.fromMap(doc.data())).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> syncHabitProgress(String userId, HabitProgress progress) async {
    final firestore = _firestore;
    if (userId.isEmpty || firestore == null) return;
    try {
      await firestore
          .collection('users')
          .doc(userId)
          .collection('habit_progress')
          .doc('${progress.habitId}_${progress.date}')
          .set({
            ...progress.toMap(),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (_) {
      // Progres lokal tetap tersedia saat offline/gagal sinkron.
    }
  }

  Future<List<HabitProgress>> fetchHabitProgress(
    String userId, {
    required String startDate,
    required String endDate,
  }) async {
    final firestore = _firestore;
    if (userId.isEmpty || firestore == null) return const [];
    try {
      final snapshot = await firestore
          .collection('users')
          .doc(userId)
          .collection('habit_progress')
          .where('date', isGreaterThanOrEqualTo: startDate)
          .where('date', isLessThanOrEqualTo: endDate)
          .get();
      return snapshot.docs
          .map((document) => HabitProgress.fromMap(document.data()))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> syncDailyProgress(String userId, DailyProgress progress) async {
    final firestore = _firestore;
    if (firestore == null) return;

    try {
      await firestore
          .collection('users')
          .doc(userId)
          .collection('daily_progress')
          .doc(progress.date)
          .set({
            ...progress.toMap(),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (_) {
      // Tetap lanjut memakai cache SQLite lokal saat offline/gagal sinkron.
    }
  }

  Future<List<DailyProgress>> fetchDailyProgress(
    String userId, {
    required String startDate,
    required String endDate,
  }) async {
    final firestore = _firestore;
    if (firestore == null) return const [];

    try {
      final snapshot = await firestore
          .collection('users')
          .doc(userId)
          .collection('daily_progress')
          .where('date', isGreaterThanOrEqualTo: startDate)
          .where('date', isLessThanOrEqualTo: endDate)
          .get();
      return snapshot.docs
          .map((doc) => DailyProgress.fromMap(doc.data()))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> syncFoodLog(String userId, FoodLog log) async {
    final firestore = _firestore;
    if (firestore == null) return;

    try {
      final reference = firestore
          .collection('users')
          .doc(userId)
          .collection('food_logs')
          .doc(log.id?.toString());
      await reference.set({
        ...log.toMap(),
        'loggedAt': Timestamp.fromDate(log.loggedAt),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      // SQLite tetap menjadi sumber data lokal saat offline/gagal sinkron.
    }
  }

  Future<void> deleteFoodLog(String userId, int id) async {
    final firestore = _firestore;
    if (firestore == null) return;

    try {
      await firestore
          .collection('users')
          .doc(userId)
          .collection('food_logs')
          .doc(id.toString())
          .delete();
    } catch (_) {
      // Penghapusan lokal tetap berhasil saat perangkat offline.
    }
  }

  Future<List<FoodLog>> fetchFoodLogs(String userId) async {
    final firestore = _firestore;
    if (firestore == null) return const [];

    try {
      final snapshot = await firestore
          .collection('users')
          .doc(userId)
          .collection('food_logs')
          .orderBy('logged_at')
          .get();
      return [
        for (final document in snapshot.docs)
          FoodLog.fromMap({
            ...document.data(),
            'id': int.tryParse(document.id),
          }),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> syncNutritionCheck(String userId, NutritionCheck check) async {
    final firestore = _firestore;
    final remoteId = check.remoteId ?? check.id?.toString();
    if (userId.isEmpty || firestore == null || remoteId == null) return;

    try {
      await firestore
          .collection('users')
          .doc(userId)
          .collection('nutrition_checks')
          .doc(remoteId)
          .set({
            ...check.toMap(),
            'checkedAt': Timestamp.fromDate(check.checkedAt),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (_) {
      // Riwayat lokal tetap tersedia saat offline/gagal sinkron.
    }
  }

  Future<List<NutritionCheck>> fetchNutritionChecks(String userId) async {
    final firestore = _firestore;
    if (firestore == null) return const [];

    try {
      final snapshot = await firestore
          .collection('users')
          .doc(userId)
          .collection('nutrition_checks')
          .orderBy('checked_at', descending: true)
          .get();
      return [
        for (final document in snapshot.docs)
          NutritionCheck.fromMap({
            ...document.data(),
            'id': int.tryParse(document.id),
            'remote_id': document.id,
          }),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> deleteNutritionCheck(String userId, String remoteId) async {
    final firestore = _firestore;
    if (userId.isEmpty || firestore == null || remoteId.isEmpty) return;

    try {
      await firestore
          .collection('users')
          .doc(userId)
          .collection('nutrition_checks')
          .doc(remoteId)
          .delete();
    } catch (_) {
      // Penghapusan lokal tetap berhasil saat offline/gagal sinkron.
    }
  }

  Future<void> syncWorkout(String userId, WorkoutSession session) async {
    final firestore = _firestore;
    if (userId.isEmpty || firestore == null || session.id == null) return;

    try {
      await firestore
          .collection('users')
          .doc(userId)
          .collection('workouts')
          .doc(session.id.toString())
          .set({
            ...session.toMap(),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (_) {
      // SQLite tetap menjadi sumber data lokal saat offline/gagal sinkron.
    }
  }

  Future<List<WorkoutSession>> fetchWorkouts(String userId) async {
    final firestore = _firestore;
    if (userId.isEmpty || firestore == null) return const [];

    try {
      final snapshot = await firestore
          .collection('users')
          .doc(userId)
          .collection('workouts')
          .orderBy('completed_at', descending: true)
          .get();
      return [
        for (final document in snapshot.docs)
          WorkoutSession.fromMap({
            ...document.data(),
            'id': int.tryParse(document.id),
          }),
      ];
    } catch (_) {
      return const [];
    }
  }
}
