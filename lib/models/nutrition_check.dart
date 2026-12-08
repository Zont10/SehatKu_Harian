class NutritionCheck {
  const NutritionCheck({
    this.id,
    this.remoteId,
    required this.name,
    required this.source,
    required this.grams,
    required this.caloriesKcal,
    required this.carbohydratesG,
    required this.proteinG,
    required this.fatG,
    required this.checkedAt,
  });

  final int? id;
  final String? remoteId;
  final String name;
  final String source;
  final double grams;
  final double caloriesKcal;
  final double carbohydratesG;
  final double proteinG;
  final double fatG;
  final DateTime checkedAt;

  NutritionCheck copyWith({int? id, String? remoteId}) => NutritionCheck(
    id: id ?? this.id,
    remoteId: remoteId ?? this.remoteId,
    name: name,
    source: source,
    grams: grams,
    caloriesKcal: caloriesKcal,
    carbohydratesG: carbohydratesG,
    proteinG: proteinG,
    fatG: fatG,
    checkedAt: checkedAt,
  );

  NutritionCheck withoutId() => NutritionCheck(
    remoteId: remoteId,
    name: name,
    source: source,
    grams: grams,
    caloriesKcal: caloriesKcal,
    carbohydratesG: carbohydratesG,
    proteinG: proteinG,
    fatG: fatG,
    checkedAt: checkedAt,
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    if (remoteId != null) 'remote_id': remoteId,
    'name': name,
    'source': source,
    'grams': grams,
    'calories_kcal': caloriesKcal,
    'carbohydrates_g': carbohydratesG,
    'protein_g': proteinG,
    'fat_g': fatG,
    'checked_at': checkedAt.toIso8601String(),
  };

  factory NutritionCheck.fromMap(Map<String, Object?> map) => NutritionCheck(
    id: map['id'] as int?,
    remoteId: map['remote_id'] as String?,
    name: map['name'] as String,
    source: map['source'] as String,
    grams: (map['grams'] as num).toDouble(),
    caloriesKcal: (map['calories_kcal'] as num).toDouble(),
    carbohydratesG: (map['carbohydrates_g'] as num).toDouble(),
    proteinG: (map['protein_g'] as num).toDouble(),
    fatG: (map['fat_g'] as num).toDouble(),
    checkedAt: DateTime.parse(map['checked_at'] as String),
  );
}
