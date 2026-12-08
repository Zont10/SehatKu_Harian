enum WorkoutCategory { outdoor, indoor, custom }

enum WorkoutIntensity { light, moderate, heavy }

class WorkoutActivity {
  const WorkoutActivity({
    required this.name,
    required this.icon,
    required this.category,
    required this.met,
  });

  final String name;
  final String icon;
  final WorkoutCategory category;
  final double met;

  static const defaults = [
    WorkoutActivity(
      name: 'Lari',
      icon: 'directions_run',
      category: WorkoutCategory.outdoor,
      met: 9.8,
    ),
    WorkoutActivity(
      name: 'Jalan Kaki',
      icon: 'directions_walk',
      category: WorkoutCategory.outdoor,
      met: 3.5,
    ),
    WorkoutActivity(
      name: 'Bersepeda',
      icon: 'directions_bike',
      category: WorkoutCategory.outdoor,
      met: 7.5,
    ),
    WorkoutActivity(
      name: 'Workout / Gym',
      icon: 'fitness_center',
      category: WorkoutCategory.indoor,
      met: 6,
    ),
    WorkoutActivity(
      name: 'Yoga / Stretching',
      icon: 'self_improvement',
      category: WorkoutCategory.indoor,
      met: 2.5,
    ),
    WorkoutActivity(
      name: 'Badminton / Futsal',
      icon: 'sports_tennis',
      category: WorkoutCategory.indoor,
      met: 7,
    ),
    WorkoutActivity(
      name: 'Berenang',
      icon: 'pool',
      category: WorkoutCategory.indoor,
      met: 8,
    ),
  ];
}

class WorkoutSession {
  const WorkoutSession({
    this.id,
    required this.activityName,
    required this.category,
    required this.intensity,
    required this.durationSeconds,
    required this.caloriesKcal,
    required this.startedAt,
    required this.completedAt,
  });

  final int? id;
  final String activityName;
  final WorkoutCategory category;
  final WorkoutIntensity intensity;
  final int durationSeconds;
  final int caloriesKcal;
  final DateTime startedAt;
  final DateTime completedAt;

  WorkoutSession copyWith({int? id}) => WorkoutSession(
    id: id ?? this.id,
    activityName: activityName,
    category: category,
    intensity: intensity,
    durationSeconds: durationSeconds,
    caloriesKcal: caloriesKcal,
    startedAt: startedAt,
    completedAt: completedAt,
  );

  WorkoutSession withoutId() => WorkoutSession(
    activityName: activityName,
    category: category,
    intensity: intensity,
    durationSeconds: durationSeconds,
    caloriesKcal: caloriesKcal,
    startedAt: startedAt,
    completedAt: completedAt,
  );

  int get durationMinutes => (durationSeconds / 60).ceil();

  static int estimateCalories({
    required double weightKg,
    required double met,
    required int durationSeconds,
    WorkoutIntensity intensity = WorkoutIntensity.moderate,
  }) {
    final intensityMultiplier = switch (intensity) {
      WorkoutIntensity.light => 0.85,
      WorkoutIntensity.moderate => 1,
      WorkoutIntensity.heavy => 1.2,
    };
    final minutes = durationSeconds / 60;
    return (met * intensityMultiplier * 3.5 * weightKg / 200 * minutes).round();
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'activity_name': activityName,
      'category': category.name,
      'intensity': intensity.name,
      'duration_seconds': durationSeconds,
      'calories_kcal': caloriesKcal,
      'started_at': startedAt.toIso8601String(),
      'completed_at': completedAt.toIso8601String(),
    };
  }

  factory WorkoutSession.fromMap(Map<String, Object?> map) {
    return WorkoutSession(
      id: map['id'] as int?,
      activityName: map['activity_name'] as String,
      category: WorkoutCategory.values.byName(map['category'] as String),
      intensity: WorkoutIntensity.values.byName(map['intensity'] as String),
      durationSeconds: (map['duration_seconds'] as num).toInt(),
      caloriesKcal: (map['calories_kcal'] as num).toInt(),
      startedAt: DateTime.parse(map['started_at'] as String),
      completedAt: DateTime.parse(map['completed_at'] as String),
    );
  }
}
