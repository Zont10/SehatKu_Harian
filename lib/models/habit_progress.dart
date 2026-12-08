class HabitProgress {
  const HabitProgress({
    required this.habitId,
    required this.date,
    required this.progress,
  });

  final int habitId;
  final String date;
  final double progress;

  factory HabitProgress.fromMap(Map<String, Object?> map) {
    return HabitProgress(
      habitId: (map['habit_id'] as num).toInt(),
      date: map['date'] as String,
      progress: (map['progress'] as num).toDouble(),
    );
  }

  Map<String, Object?> toMap() {
    return {'habit_id': habitId, 'date': date, 'progress': progress};
  }
}
