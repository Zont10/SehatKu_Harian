import 'package:flutter_test/flutter_test.dart';
import 'package:sehatku_harian/models/daily_progress.dart';

void main() {
  test('sleep duration supports crossing midnight', () {
    expect(
      DailyProgress.sleepDurationMinutes(
        startMinutes: 22 * 60,
        endMinutes: 6 * 60,
      ),
      8 * 60,
    );
  });

  test('sleep duration is zero when both times are identical', () {
    expect(
      DailyProgress.sleepDurationMinutes(
        startMinutes: 22 * 60,
        endMinutes: 22 * 60,
      ),
      0,
    );
  });

  test('progress percentage is clamped between zero and one', () {
    expect(DailyProgress.percentage(250, 1000), 0.25);
    expect(DailyProgress.percentage(1200, 1000), 1);
    expect(DailyProgress.percentage(0, 0), 0);
  });

  test('mood and mood note survive map serialization', () {
    const progress = DailyProgress(
      date: '2026-12-08',
      sleepMinutes: 450,
      mood: 'energetic',
      moodNote: 'Siap beraktivitas',
    );

    final restored = DailyProgress.fromMap(progress.toMap());

    expect(restored.mood, 'energetic');
    expect(restored.moodNote, 'Siap beraktivitas');
    expect(restored.sleepMinutes, 450);
  });
}
