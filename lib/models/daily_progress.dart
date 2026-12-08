class DailyProgress {
  const DailyProgress({
    required this.date,
    this.waterMl = 0,
    this.exerciseMinutes = 0,
    this.sleepMinutes = 0,
    this.sleepStart,
    this.sleepEnd,
    this.mood,
    this.moodNote,
  });

  final String date;
  final int waterMl;
  final int exerciseMinutes;
  final int sleepMinutes;
  final String? sleepStart;
  final String? sleepEnd;
  final String? mood;
  final String? moodNote;

  factory DailyProgress.fromMap(Map<String, Object?> map) {
    return DailyProgress(
      date: map['date'] as String,
      waterMl: (map['water_ml'] as num?)?.toInt() ?? 0,
      exerciseMinutes: (map['exercise_minutes'] as num?)?.toInt() ?? 0,
      sleepMinutes: (map['sleep_minutes'] as num?)?.toInt() ?? 0,
      sleepStart: map['sleep_start'] as String?,
      sleepEnd: map['sleep_end'] as String?,
      mood: map['mood'] as String?,
      moodNote: map['mood_note'] as String?,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'date': date,
      'water_ml': waterMl,
      'exercise_minutes': exerciseMinutes,
      'sleep_minutes': sleepMinutes,
      'sleep_start': sleepStart,
      'sleep_end': sleepEnd,
      'mood': mood,
      'mood_note': moodNote,
    };
  }

  DailyProgress copyWith({
    int? waterMl,
    int? exerciseMinutes,
    int? sleepMinutes,
    String? sleepStart,
    String? sleepEnd,
    String? mood,
    String? moodNote,
  }) {
    return DailyProgress(
      date: date,
      waterMl: waterMl ?? this.waterMl,
      exerciseMinutes: exerciseMinutes ?? this.exerciseMinutes,
      sleepMinutes: sleepMinutes ?? this.sleepMinutes,
      sleepStart: sleepStart ?? this.sleepStart,
      sleepEnd: sleepEnd ?? this.sleepEnd,
      mood: mood ?? this.mood,
      moodNote: moodNote ?? this.moodNote,
    );
  }

  static String dateKey([DateTime? date]) {
    final value = date ?? DateTime.now();
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }

  static int sleepDurationMinutes({
    required int startMinutes,
    required int endMinutes,
  }) {
    if (startMinutes == endMinutes) return 0;
    var duration = endMinutes - startMinutes;
    if (duration < 0) duration += 24 * 60;
    return duration.clamp(0, 24 * 60);
  }

  static double percentage(int actual, int target) {
    if (target <= 0) return 0;
    return (actual / target).clamp(0.0, 1.0);
  }
}
