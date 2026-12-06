import 'package:flutter/foundation.dart';

import '../database/database_helper.dart';
import '../models/nutrition_check.dart';
import '../services/firestore_sync_service.dart';

class NutritionCheckProvider extends ChangeNotifier {
  NutritionCheckProvider({
    DatabaseHelper? database,
    FirestoreSyncService? syncService,
  }) : _database = database ?? DatabaseHelper.instance,
       _syncService = syncService ?? FirestoreSyncService();

  final DatabaseHelper _database;
  final FirestoreSyncService _syncService;
  List<NutritionCheck> _checks = [];
  bool _isLoading = false;

  List<NutritionCheck> get checks => List.unmodifiable(_checks);
  bool get isLoading => _isLoading;

  Future<void> load(String uid) async {
    _isLoading = true;
    notifyListeners();
    try {
      _checks = await _database.getNutritionChecks(uid);
      if (_checks.isEmpty) {
        final remoteChecks = await _syncService.fetchNutritionChecks(uid);
        for (final check in remoteChecks) {
          await _database.insertNutritionCheck(uid, check);
        }
        if (remoteChecks.isNotEmpty) {
          _checks = await _database.getNutritionChecks(uid);
        }
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> add(String uid, NutritionCheck check) async {
    final id = await _database.insertNutritionCheck(uid, check);
    await _syncService.syncNutritionCheck(uid, check.copyWith(id: id));
    await load(uid);
  }
}
