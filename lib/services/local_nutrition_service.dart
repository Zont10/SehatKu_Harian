import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/nutrition_product.dart';

class LocalNutritionService {
  Future<List<NutritionProduct>> search(String query) async {
    final raw = await rootBundle.loadString('assets/data/gizi_indonesia.json');
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    final normalized = query.trim().toLowerCase();
    final terms = normalized
        .split(RegExp(r'\s+'))
        .where((term) => term.isNotEmpty)
        .toList();
    return decoded
        .whereType<Map>()
        .map(
          (item) =>
              NutritionProduct.fromLocalJson(Map<String, dynamic>.from(item)),
        )
        .where((item) {
          final searchableText = item.searchableText;
          final matchesWholeQuery = searchableText.contains(normalized);
          final matchesTerms = terms.every(searchableText.contains);
          return (matchesWholeQuery || matchesTerms) && item.hasNutrition;
        })
        .toList();
  }
}
