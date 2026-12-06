enum MealType { breakfast, lunch, dinner, snack }

class FoodLog {
  const FoodLog({
    this.id,
    required this.name,
    required this.source,
    required this.mealType,
    required this.grams,
    required this.caloriesKcal,
    required this.carbohydratesG,
    required this.proteinG,
    required this.fatG,
    required this.loggedAt,
  });

  final int? id;
  final String name;
  final String source;
  final MealType mealType;
  final double grams;
  final double caloriesKcal;
  final double carbohydratesG;
  final double proteinG;
  final double fatG;
  final DateTime loggedAt;

  FoodLog copyWith({int? id}) => FoodLog(
    id: id ?? this.id,
    name: name,
    source: source,
    mealType: mealType,
    grams: grams,
    caloriesKcal: caloriesKcal,
    carbohydratesG: carbohydratesG,
    proteinG: proteinG,
    fatG: fatG,
    loggedAt: loggedAt,
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'name': name,
    'source': source,
    'meal_type': mealType.name,
    'grams': grams,
    'calories_kcal': caloriesKcal,
    'carbohydrates_g': carbohydratesG,
    'protein_g': proteinG,
    'fat_g': fatG,
    'logged_at': loggedAt.toIso8601String(),
  };

  factory FoodLog.fromMap(Map<String, Object?> map) => FoodLog(
    id: map['id'] as int?,
    name: map['name'] as String,
    source: map['source'] as String,
    mealType: MealType.values.byName(map['meal_type'] as String),
    grams: (map['grams'] as num).toDouble(),
    caloriesKcal: (map['calories_kcal'] as num).toDouble(),
    carbohydratesG: (map['carbohydrates_g'] as num).toDouble(),
    proteinG: (map['protein_g'] as num).toDouble(),
    fatG: (map['fat_g'] as num).toDouble(),
    loggedAt: DateTime.parse(map['logged_at'] as String),
  );
}
