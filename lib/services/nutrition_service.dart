import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/nutrition_product.dart';

class NutritionService {
  static const _retryableStatusCodes = {429, 502, 503, 504};

  NutritionService({
    http.Client? client,
    this._timeout = ApiConfig.defaultTimeout,
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final Duration _timeout;

  Future<List<NutritionProduct>> search(String query) async {
    final normalizedQuery = query.trim();
    if (normalizedQuery.isEmpty) {
      throw ArgumentError.value(
        query,
        'query',
        'Kata kunci tidak boleh kosong.',
      );
    }

    final uri = Uri.https(ApiConfig.baseHost, ApiConfig.searchPath, {
      'search_terms': normalizedQuery,
      'search_simple': '1',
      'action': 'process',
      'json': '1',
      'page_size': ApiConfig.defaultPageSize.toString(),
      'fields': ApiConfig.searchFields,
    });
    final response = await _get(uri);

    if (response.statusCode != 200) {
      throw NutritionServiceException.forStatusCode(response.statusCode);
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['products'] is! List) {
      throw const FormatException('Format respons gizi tidak valid.');
    }

    return (decoded['products'] as List)
        .whereType<Map>()
        .map(
          (product) =>
              NutritionProduct.fromJson(Map<String, dynamic>.from(product)),
        )
        .where((product) => product.name.isNotEmpty && product.hasNutrition)
        .toList();
  }

  Future<http.Response> _get(Uri uri) async {
    var attempt = 0;
    while (true) {
      final response = await _client
          .get(
            uri,
            headers: const {'User-Agent': ApiConfig.userAgent},
          )
          .timeout(_timeout);
      if (response.statusCode == 200) return response;

      final canRetry =
          _retryableStatusCodes.contains(response.statusCode) && attempt < 2;
      if (!canRetry) {
        throw NutritionServiceException.forStatusCode(response.statusCode);
      }

      attempt++;
      await Future<void>.delayed(Duration(milliseconds: 500 * attempt));
    }
  }

  void close() => _client.close();
}

class NutritionServiceException implements Exception {
  const NutritionServiceException(this.message);

  final String message;

  factory NutritionServiceException.forStatusCode(int statusCode) {
    final message = switch (statusCode) {
      429 => 'Terlalu banyak permintaan ke layanan gizi. Tunggu sebentar lalu coba lagi.',
      502 || 503 || 504 =>
        'Layanan Open Food Facts sedang tidak tersedia (HTTP $statusCode). '
            'Coba beberapa saat lagi.',
      _ => 'Pencarian gizi gagal (HTTP $statusCode).',
    };
    return NutritionServiceException(message);
  }

  @override
  String toString() => message;
}
