import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/nutrition_product.dart';
import '../services/nutrition_service.dart';
import '../utils/app_colors.dart';
import '../utils/format_helper.dart';
import '../widgets/app_brand_header.dart';
import '../widgets/sehatku_drawer.dart';

class HalamanGizi extends StatefulWidget {
  const HalamanGizi({super.key});

  @override
  State<HalamanGizi> createState() => _HalamanGiziState();
}

class _HalamanGiziState extends State<HalamanGizi> {
  final _formKey = GlobalKey<FormState>();
  final _queryController = TextEditingController();
  late final NutritionService _nutritionService;
  Future<List<NutritionProduct>>? _searchFuture;

  @override
  void initState() {
    super.initState();
    _nutritionService = NutritionService();
  }

  @override
  void dispose() {
    _queryController.dispose();
    _nutritionService.close();
    super.dispose();
  }

  void _search() {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _searchFuture = _nutritionService.search(_queryController.text);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const AppBrandHeader(compact: true),
      ),
      drawer: const SehatkuDrawer(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Cari produk makanan untuk melihat kandungan gizinya per 100 g.',
          ),
          const SizedBox(height: 16),
          Form(
            key: _formKey,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _queryController,
                    textInputAction: TextInputAction.search,
                    onFieldSubmitted: (_) => _search(),
                    decoration: const InputDecoration(
                      labelText: 'Nama makanan',
                      hintText: 'Contoh: oatmeal',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Masukkan nama makanan.'
                        : null,
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _search,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(52, 56),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: const Icon(Icons.search),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_searchFuture == null)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Hasil pencarian menyajikan data Open Food Facts. '
                  'Ketersediaan informasi gizi bergantung pada data produk.',
                ),
              ),
            )
          else
            FutureBuilder<List<NutritionProduct>>(
              future: _searchFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError) {
                  final error = snapshot.error;
                  final String message;
                  if (error is TimeoutException) {
                    message = 'Permintaan terlalu lama. Periksa koneksi, lalu coba lagi.';
                  } else if (error is NutritionServiceException) {
                    message = error.message;
                  } else {
                    message = 'Pencarian gizi gagal: $error';
                  }
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(message),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: _search,
                              icon: const Icon(Icons.refresh),
                              label: const Text('Coba lagi'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final products = snapshot.data ?? [];
                if (products.isEmpty) {
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Tidak ada produk dengan informasi gizi yang cocok. '
                        'Coba kata kunci lain.',
                      ),
                    ),
                  );
                }

                return Column(
                  children: [
                    for (final product in products)
                      _NutritionCard(product: product),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _NutritionCard extends StatelessWidget {
  const _NutritionCard({required this.product});

  final NutritionProduct product;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (product.imageUrl != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Image.network(
                      product.imageUrl!,
                      width: 64,
                      height: 64,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.fastfood_outlined, size: 48),
                    ),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (product.brands.isNotEmpty)
                        Text(
                          product.brands,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Informasi gizi per 100 g',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _NutritionChip(
                  label: 'Energi',
                  value: formatNilaiDenganSatuan(product.energyKcal, 'kcal'),
                ),
                _NutritionChip(
                  label: 'Protein',
                  value: formatNilaiDenganSatuan(product.proteinG, 'g'),
                ),
                _NutritionChip(
                  label: 'Karbohidrat',
                  value: formatNilaiDenganSatuan(product.carbohydratesG, 'g'),
                ),
                _NutritionChip(
                  label: 'Lemak',
                  value: formatNilaiDenganSatuan(product.fatG, 'g'),
                ),
                _NutritionChip(
                  label: 'Gula',
                  value: formatNilaiDenganSatuan(product.sugarsG, 'g'),
                ),
                _NutritionChip(
                  label: 'Natrium',
                  value: formatNilaiDenganSatuan(product.sodiumG, 'g'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NutritionChip extends StatelessWidget {
  const _NutritionChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Chip(label: Text('$label: $value'));
  }
}
