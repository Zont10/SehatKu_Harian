import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/health_profile.dart';

class ProfileService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<bool> isProfileSetupComplete(String uid) async {
    final preferences = await SharedPreferences.getInstance();
    final cached = preferences.getBool(_setupCompleteKey(uid));
    if (cached == true) return true;

    try {
      final snapshot = await _firestore.collection('users').doc(uid).get();
      final complete = snapshot.data()?['isProfileSetupComplete'] == true;
      await preferences.setBool(_setupCompleteKey(uid), complete);
      return complete;
    } on FirebaseException {
      return cached ?? false;
    }
  }

  Future<void> saveProfile(String uid, HealthProfile profile) async {
    await _firestore.collection('users').doc(uid).set({
      'nama': profile.namaPanggilan,
      'healthProfile': profile.toMap(),
      'isProfileSetupComplete': true,
      'profileUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_setupCompleteKey(uid), true);
    await preferences.setString(_profileKey(uid), jsonEncode(profile.toMap()));
    await _cacheTargets(preferences, uid, profile);
  }

  Future<HealthProfile?> getCachedProfile(String uid) async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = preferences.getString(_profileKey(uid));
    if (encoded == null) return null;

    final map = jsonDecode(encoded);
    if (map is! Map) return null;
    return HealthProfile.fromMap(Map<String, dynamic>.from(map));
  }

  Future<void> _cacheTargets(
    SharedPreferences preferences,
    String uid,
    HealthProfile profile,
  ) async {
    await preferences.setInt(_targetWaterKey(uid), profile.targetAirMl);
    await preferences.setInt(_targetCaloriesKey(uid), profile.targetKaloriKcal);
    await preferences.setInt(
      _targetExerciseKey(uid),
      profile.targetOlahragaMenit,
    );
    await preferences.setInt(_targetSleepKey(uid), profile.targetTidurMenit);
  }

  String _setupCompleteKey(String uid) => 'profile_setup_complete_$uid';

  String _profileKey(String uid) => 'health_profile_$uid';

  String _targetWaterKey(String uid) => 'target_water_$uid';

  String _targetCaloriesKey(String uid) => 'target_calories_$uid';

  String _targetExerciseKey(String uid) => 'target_exercise_$uid';

  String _targetSleepKey(String uid) => 'target_sleep_$uid';
}
