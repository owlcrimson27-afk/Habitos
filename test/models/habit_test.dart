import 'package:auren/models/habit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HabitCategory', () {
    test('parses stored category and maps it to the matching tree', () {
      final category = HabitCategory.fromValue('intellectual');

      expect(category, HabitCategory.intellectual);
      expect(category.treeKey, 'wisdom');
    });

    test('rejects unknown values instead of misclassifying them', () {
      expect(() => HabitCategory.fromValue('unknown'), throwsFormatException);
    });
  });

  test('reads weekly schedule and completion data from a stored habit', () {
    final habit = Habit.fromJson({
      'id': 'habit-id',
      'title': 'Leer',
      'category': 'intellectual',
      'habit_type': 'build',
      'frequency': 'weekly',
      'target_value': 20,
      'target_unit': 'minutos',
      'is_paused': false,
      'done_today': true,
      'habit_schedules': [
        {'reminder_time': '08:30:00', 'days_of_week': [1, 3, 5]},
      ],
    });

    expect(habit.targetValue, 20);
    expect(habit.reminderTime, '08:30');
    expect(habit.daysOfWeek, [1, 3, 5]);
    expect(habit.doneToday, isTrue);
    expect(habit.frequency, 'weekly');
  });
}
