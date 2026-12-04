import 'package:flutter_test/flutter_test.dart';
import 'package:sehatku_harian/models/habit.dart';

void main() {
  test('habit progress resets when its saved date is not today', () {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final habit = Habit.fromMap({
      'id': 1,
      'name': 'Minum air',
      'target': 8,
      'unit': 'gelas',
      'progress': 5,
      'progress_date': Habit.dateKey(yesterday),
    });

    expect(habit.progress, 0);
    expect(habit.progressDate, Habit.dateKey(yesterday));
  });

  test('habit progress is retained when its saved date is today', () {
    final habit = Habit.fromMap({
      'id': 1,
      'name': 'Olahraga',
      'target': 30,
      'unit': 'menit',
      'progress': 15,
      'progress_date': Habit.dateKey(),
    });

    expect(habit.progress, 15);
  });
}
