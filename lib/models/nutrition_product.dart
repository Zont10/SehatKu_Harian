class NutritionProduct {
  const NutritionProduct({
    required this.name,
    required this.brands,
    required this.imageUrl,
    required this.energyKcal,
    required this.proteinG,
    required this.carbohydratesG,
    required this.fatG,
    required this.sugarsG,
    required this.sodiumG,
  });

  final String name;
  final String brands;
  final String? imageUrl;
  final double? energyKcal;
  final double? proteinG;
  final double? carbohydratesG;
  final double? fatG;
  final double? sugarsG;
  final double? sodiumG;

  bool get hasNutrition =>
      energyKcal != null ||
      proteinG != null ||
      carbohydratesG != null ||
      fatG != null ||
      sugarsG != null ||
      sodiumG != null;

  factory NutritionProduct.fromJson(Map<String, dynamic> json) {
    final rawNutrients = json['nutriments'];
    final nutrients = rawNutrients is Map
        ? Map<String, dynamic>.from(rawNutrients)
        : <String, dynamic>{};

    double? value(String key) {
      final raw = nutrients[key];
      if (raw is num) return raw.toDouble();
      return raw is String ? double.tryParse(raw) : null;
    }

    return NutritionProduct(
      name: (json['product_name'] as String? ?? '').trim(),
      brands: (json['brands'] as String? ?? '').trim(),
      imageUrl: json['image_front_small_url'] as String?,
      energyKcal: value('energy-kcal_100g'),
      proteinG: value('proteins_100g'),
      carbohydratesG: value('carbohydrates_100g'),
      fatG: value('fat_100g'),
      sugarsG: value('sugars_100g'),
      sodiumG: value('sodium_100g'),
    );
  }
}
