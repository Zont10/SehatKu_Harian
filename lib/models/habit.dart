class Habit {
  const Habit({
    this.id,
    required this.name,
    required this.target,
    required this.unit,
    this.progress = 0,
    required this.progressDate,
  });

  final int? id;
  final String name;
  final double target;
  final String unit;
  final double progress;
  final String progressDate;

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
      name: map['name'] as String,
      target: (map['target'] as num).toDouble(),
      unit: map['unit'] as String,
      progress: progressDate == dateKey()
          ? (map['progress'] as num).toDouble()
          : 0,
      progressDate: progressDate,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'target': target,
      'unit': unit,
      'progress': progress,
      'progress_date': progressDate,
    };
  }
}
