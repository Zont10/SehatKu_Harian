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
    this.source = 'Open Food Facts',
    this.servingQuantityG,
    this.aliases = const [],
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
  final String source;
  final double? servingQuantityG;
  final List<String> aliases;

  String get searchableText => [name, ...aliases].join(' ').toLowerCase();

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
      source: 'Open Food Facts',
      servingQuantityG: _number(json['serving_quantity']),
    );
  }

  factory NutritionProduct.fromLocalJson(Map<String, dynamic> json) {
    double? number(dynamic value) =>
        value is num ? value.toDouble() : double.tryParse('$value');
    final rawAliases = json['aliases'];
    final aliases = rawAliases is List
        ? rawAliases.whereType<String>().toList()
        : const <String>[];
    return NutritionProduct(
      name: (json['name'] as String? ?? '').trim(),
      brands: 'TKPI Indonesia',
      imageUrl: null,
      energyKcal: number(json['energy_kcal_100g']),
      proteinG: number(json['protein_g_100g']),
      carbohydratesG: number(json['carbohydrates_g_100g']),
      fatG: number(json['fat_g_100g']),
      sugarsG: null,
      sodiumG: null,
      source: 'TKPI Indonesia',
      aliases: aliases,
    );
  }

  static double? _number(dynamic value) {
    if (value is num) return value.toDouble();
    final text = '$value'.replaceAll(',', '.');
    final match = RegExp(r'\d+(?:\.\d+)?').firstMatch(text);
    return match == null ? null : double.tryParse(match.group(0)!);
  }
}
