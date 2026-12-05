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
}
