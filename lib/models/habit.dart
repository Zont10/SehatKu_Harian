class Habit {
  const Habit({
    this.id,
    this.userId,
    required this.name,
    required this.target,
    required this.unit,
    this.progress = 0,
    required this.progressDate,
    this.presetKey,
  });

  final int? id;
  final String? userId;
  final String name;
  final double target;
  final String unit;
  final double progress;
  final String progressDate;
  final String? presetKey;

  static String dateKey([DateTime? date]) {
    final value = date ?? DateTime.now();
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }

  factory Habit.fromMap(Map<String, Object?> map) {
    final progressDate = map['progress_date'] as String? ?? '';
    return Habit(
      id: map['id'] as int?,
      userId: map['user_id'] as String?,
      name: map['name'] as String,
      target: (map['target'] as num).toDouble(),
      unit: map['unit'] as String,
      progress: progressDate == dateKey()
          ? (map['progress'] as num).toDouble()
          : 0,
      progressDate: progressDate,
      presetKey: map['preset_key'] as String?,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      'name': name,
      'target': target,
      'unit': unit,
      'progress': progress,
      'progress_date': progressDate,
      if (presetKey != null) 'preset_key': presetKey,
    };
  }

  Habit copyWith({
    int? id,
    String? userId,
    String? name,
    double? target,
    String? unit,
    double? progress,
    String? progressDate,
    String? presetKey,
  }) {
    return Habit(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      target: target ?? this.target,
      unit: unit ?? this.unit,
      progress: progress ?? this.progress,
      progressDate: progressDate ?? this.progressDate,
      presetKey: presetKey ?? this.presetKey,
    );
  }
}
