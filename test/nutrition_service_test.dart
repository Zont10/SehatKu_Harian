import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sehatku_harian/services/local_nutrition_service.dart';
import 'package:sehatku_harian/services/nutrition_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('search parses nutrition values per 100 g', () async {
    late Uri requestedUri;
    final client = MockClient((request) async {
      requestedUri = request.url;
      return http.Response(
        jsonEncode({
          'products': [
            {
              'product_name': 'Oatmeal',
              'brands': 'Example',
              'nutriments': {'energy-kcal_100g': 370, 'proteins_100g': 13.5},
            },
          ],
        }),
        200,
      );
    });
    final service = NutritionService(client: client);
    addTearDown(service.close);

    final products = await service.search(' oatmeal ');

    expect(requestedUri.queryParameters['search_terms'], 'oatmeal');
    expect(products, hasLength(1));
    expect(products.single.name, 'Oatmeal');
    expect(products.single.energyKcal, 370);
    expect(products.single.proteinG, 13.5);
  });

  test('search reports an HTTP failure', () async {
    final service = NutritionService(
      client: MockClient((_) async => http.Response('Unavailable', 503)),
    );
    addTearDown(service.close);

    await expectLater(
      service.search('oatmeal'),
      throwsA(
        isA<NutritionServiceException>().having(
          (error) => error.message,
          'message',
          contains('HTTP 503'),
        ),
      ),
    );
  });

  test('search retries a temporary server failure', () async {
    var requestCount = 0;
    final service = NutritionService(
      client: MockClient((_) async {
        requestCount++;
        if (requestCount == 1) return http.Response('Unavailable', 503);
        return http.Response(
          jsonEncode({
            'products': [
              {
                'product_name': 'Oatmeal',
                'nutriments': {'proteins_100g': 13.5},
              },
            ],
          }),
          200,
        );
      }),
    );
    addTearDown(service.close);

    final products = await service.search('oatmeal');

    expect(requestCount, 2);
    expect(products.single.name, 'Oatmeal');
  });

  test('search times out when the API does not respond', () async {
    final client = MockClient((_) => Completer<http.Response>().future);
    final service = NutritionService(
      client: client,
      timeout: const Duration(milliseconds: 10),
    );
    addTearDown(service.close);

    await expectLater(
      service.search('oatmeal'),
      throwsA(isA<TimeoutException>()),
    );
  });

  test('local nutrition search supports Indonesian aliases', () async {
    final products = await LocalNutritionService().search('mi goreng');

    expect(products, isNotEmpty);
    expect(products.first.name, 'Mie goreng');
  });
}
