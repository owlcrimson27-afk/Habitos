enum HabitCategory {
  physical('Físico', 'vitality'),
  intellectual('Intelectual', 'wisdom'),
  mental('Mental', 'serenity'),
  emotional('Emocional', 'serenity'),
  personal('Personal', 'discipline'),
  spiritual('Espiritual', 'faith');

  const HabitCategory(this.label, this.treeKey);
  final String label;
  final String treeKey;

  static HabitCategory fromValue(Object? value) => HabitCategory.values.firstWhere(
        (category) => category.name == value,
        orElse: () => throw FormatException('Unknown habit category: $value'),
      );
}

enum HabitType { build, reduce }

class Habit {
  const Habit({
    required this.id,
    required this.title,
    required this.category,
    required this.type,
    required this.frequency,
    required this.targetValue,
    required this.targetUnit,
    required this.isPaused,
    required this.doneToday,
    this.description = '',
    this.reminderTime,
    this.daysOfWeek = const [1, 2, 3, 4, 5, 6, 7],
  });

  final String id;
  final String title;
  final HabitCategory category;
  final HabitType type;
  final String frequency;
  final double targetValue;
  final String targetUnit;
  final bool isPaused;
  final bool doneToday;
  final String description;
  final String? reminderTime;
  final List<int> daysOfWeek;

  factory Habit.fromJson(Map<String, dynamic> json) {
    final schedules = json['habit_schedules'] as List<dynamic>? ?? const [];
    final schedule = schedules.isEmpty ? null : schedules.first as Map<String, dynamic>;
    final rawTime = schedule?['reminder_time'] as String?;
    final rawDays = schedule?['days_of_week'] as List<dynamic>?;
    return Habit(
      id: json['id'] as String,
      title: json['title'] as String,
      category: HabitCategory.fromValue(json['category']),
      type: json['habit_type'] == 'reduce' ? HabitType.reduce : HabitType.build,
      frequency: json['frequency'] as String? ?? 'daily',
      targetValue: (json['target_value'] as num?)?.toDouble() ?? 1,
      targetUnit: json['target_unit'] as String? ?? 'veces',
      isPaused: json['is_paused'] as bool? ?? false,
      doneToday: json['done_today'] as bool? ?? false,
      description: json['description'] as String? ?? '',
      reminderTime: rawTime == null ? null : rawTime.substring(0, 5),
      daysOfWeek: rawDays?.map((day) => (day as num).toInt()).toList() ?? const [1, 2, 3, 4, 5, 6, 7],
    );
  }
}
