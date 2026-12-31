import 'dart:convert';

import '../models/habit.dart';
import 'local_state_store.dart';

class HabitRepository {
  HabitRepository({LocalStateStore? store}) : _store = store ?? PlatformLocalStateStore();

  final LocalStateStore _store;
  Map<String, dynamic>? _state;
  Future<Map<String, dynamic>>? _loadingState;
  static int _idSequence = 0;
  static const _treeKeys = ['vitality', 'wisdom', 'serenity', 'discipline', 'faith'];

  static Map<String, dynamic> _initialState() => {
        'schema_version': 1,
        'profile': {'display_name': '', 'total_xp': 0},
        'habits': <Map<String, dynamic>>[],
        'completions': <Map<String, dynamic>>[],
        'trees': [
          for (final key in _treeKeys) {'tree_key': key, 'growth_xp': 0, 'stage': 0},
        ],
        'pet': {'name': 'Lumi', 'experience': 0, 'evolution_stage': 0},
        'pet_interactions': <Map<String, dynamic>>[],
        'tutorial_step': 0,
      };

  Future<Map<String, dynamic>> _readState() {
    final cached = _state;
    if (cached != null) return Future.value(cached);
    final loading = _loadingState;
    if (loading != null) return loading;
    final future = _loadState();
    _loadingState = future;
    return future.whenComplete(() {
      _loadingState = null;
    });
  }

  Future<Map<String, dynamic>> _loadState() async {
    final encoded = await _store.read();
    if (encoded == null) {
      return _state = _initialState();
    }

    final decoded = jsonDecode(encoded);
    if (decoded is! Map<String, dynamic> || decoded['schema_version'] != 1) {
      throw const FormatException('Los datos locales de AUREN no tienen un formato compatible.');
    }
    return _state = decoded;
  }

  Future<T> _update<T>(T Function(Map<String, dynamic> state) action) async {
    final currentState = await _readState();
    final state = jsonDecode(jsonEncode(currentState)) as Map<String, dynamic>;
    final result = action(state);
    await _store.write(jsonEncode(state));
    _state = state;
    return result;
  }

  Future<Map<String, dynamic>> profile() async {
    final state = await _readState();
    return Map<String, dynamic>.from(state['profile'] as Map);
  }

  Future<List<Habit>> habits() async {
    final state = await _readState();
    final today = _dateKey(DateTime.now());
    final completions = state['completions'] as List<dynamic>;
    final completedIds = completions
        .where((row) => (row as Map)['completed_on'] == today)
        .map((row) => (row as Map)['habit_id'] as String)
        .toSet();
    return (state['habits'] as List<dynamic>).map((raw) {
      final row = Map<String, dynamic>.from(raw as Map);
      row['done_today'] = completedIds.contains(row['id']);
      return Habit.fromJson(row);
    }).toList();
  }

  Future<void> saveHabit({
    String? id,
    required String title,
    required String description,
    required HabitCategory category,
    required HabitType type,
    required String frequency,
    required double targetValue,
    required String targetUnit,
    required List<int> daysOfWeek,
    String? reminderTime,
  }) async {
    final cleanTitle = title.trim();
    final cleanUnit = targetUnit.trim();
    final cleanDescription = description.trim();
    if (cleanTitle.isEmpty || cleanTitle.length > 80) {
      throw ArgumentError('El nombre del hábito debe tener entre 1 y 80 caracteres.');
    }
    if (cleanDescription.length > 500 || cleanUnit.isEmpty || cleanUnit.length > 24) {
      throw ArgumentError('Revisa la descripción y la unidad del objetivo.');
    }
    if (!targetValue.isFinite || targetValue <= 0 || targetValue > 100000) {
      throw ArgumentError('El objetivo debe ser mayor que 0 y no superar 100000.');
    }
    if (frequency != 'daily' && frequency != 'weekly') {
      throw ArgumentError('La frecuencia seleccionada no es válida.');
    }
    final days = frequency == 'daily'
        ? <int>[1, 2, 3, 4, 5, 6, 7]
        : (daysOfWeek.toSet().toList()..sort());
    if (days.isEmpty || days.any((day) => day < 1 || day > 7)) {
      throw ArgumentError('Selecciona al menos un día válido.');
    }

    await _update<void>((state) {
      final habits = state['habits'] as List<dynamic>;
      final index = id == null ? -1 : habits.indexWhere((row) => (row as Map)['id'] == id);
      if (id != null && index < 0) throw StateError('No se encontró el hábito que quieres editar.');
      final previous = index < 0 ? <String, dynamic>{} : Map<String, dynamic>.from(habits[index] as Map);
      final schedule = {
        'reminder_time': reminderTime == null
            ? null
            : reminderTime.length == 5
                ? '$reminderTime:00'
                : reminderTime,
        'days_of_week': days,
      };
      final habit = <String, dynamic>{
        ...previous,
        'id': id ?? _newId(),
        'title': cleanTitle,
        'description': cleanDescription,
        'category': category.name,
        'habit_type': type.name,
        'frequency': frequency,
        'target_value': targetValue,
        'target_unit': cleanUnit,
        'is_paused': previous['is_paused'] as bool? ?? false,
        'habit_schedules': [schedule],
      };
      if (index < 0) {
        habits.add(habit);
      } else {
        habits[index] = habit;
      }
    });
  }

  Future<int> complete(String habitId, {double amount = 1}) async {
    if (!amount.isFinite || amount <= 0 || amount > 100000) {
      throw ArgumentError('El progreso debe ser mayor que 0 y no superar 100000.');
    }
    return _update<int>((state) {
      final habits = state['habits'] as List<dynamic>;
      final index = habits.indexWhere((row) => (row as Map)['id'] == habitId);
      if (index < 0) throw StateError('No se encontró este hábito.');
      final habit = Map<String, dynamic>.from(habits[index] as Map);
      if (habit['is_paused'] == true) throw StateError('Este hábito está en pausa.');
      if (amount < (habit['target_value'] as num).toDouble()) {
        throw StateError('Aún no has alcanzado el objetivo de este hábito.');
      }

      final today = DateTime.now();
      final date = _dateKey(today);
      final schedules = habit['habit_schedules'] as List<dynamic>;
      if (habit['frequency'] == 'weekly' && schedules.isNotEmpty) {
        final days = (schedules.first as Map)['days_of_week'] as List<dynamic>;
        if (!days.any((day) => (day as num).toInt() == today.weekday)) {
          throw StateError('Este hábito no está programado para hoy.');
        }
      }
      final completions = state['completions'] as List<dynamic>;
      if (completions.any((row) => (row as Map)['habit_id'] == habitId && row['completed_on'] == date)) {
        return 0;
      }

      final rewarded = habit['habit_type'] == HabitType.reduce.name ? 10 : 15;
      completions.add({
        'habit_id': habitId,
        'completed_on': date,
        'amount': amount,
        'rewarded': true,
        'habits': {'category': habit['category']},
      });

      final profile = state['profile'] as Map<String, dynamic>;
      profile['total_xp'] = (profile['total_xp'] as num).toInt() + rewarded;
      final category = HabitCategory.fromValue(habit['category']);
      final trees = state['trees'] as List<dynamic>;
      final tree = trees.cast<Map>().firstWhere((item) => item['tree_key'] == category.treeKey);
      final treeXp = (tree['growth_xp'] as num).toInt() + rewarded;
      tree['growth_xp'] = treeXp;
      tree['stage'] = (treeXp ~/ 100).clamp(0, 4);

      final pet = state['pet'] as Map<String, dynamic>;
      final petXp = (pet['experience'] as num).toInt() + rewarded;
      pet['experience'] = petXp;
      pet['evolution_stage'] = (petXp ~/ 200).clamp(0, 4);
      return rewarded;
    });
  }

  Future<void> setPaused(Habit habit, bool paused) => _update<void>((state) {
        final rows = state['habits'] as List<dynamic>;
        final index = rows.indexWhere((row) => (row as Map)['id'] == habit.id);
        if (index < 0) throw StateError('No se encontró este hábito.');
        (rows[index] as Map<String, dynamic>)['is_paused'] = paused;
      });

  Future<void> deleteHabit(String habitId) => _update<void>((state) {
        (state['habits'] as List<dynamic>).removeWhere((row) => (row as Map)['id'] == habitId);
        (state['completions'] as List<dynamic>).removeWhere((row) => (row as Map)['habit_id'] == habitId);
      });

  Future<List<Map<String, dynamic>>> trees() async {
    final state = await _readState();
    final rows = (state['trees'] as List<dynamic>).map((row) => Map<String, dynamic>.from(row as Map)).toList();
    rows.sort((left, right) => (left['tree_key'] as String).compareTo(right['tree_key'] as String));
    return rows;
  }

  Future<Map<String, dynamic>> pet() async {
    final state = await _readState();
    return Map<String, dynamic>.from(state['pet'] as Map);
  }

  Future<void> interactWithPet(String interaction) {
    if (!{'feed', 'rest', 'play'}.contains(interaction)) {
      throw ArgumentError('La interacción seleccionada no es válida.');
    }
    return _update<void>((state) {
      final interactions = state['pet_interactions'] as List<dynamic>;
      interactions.add({
        'interaction': interaction,
        'created_at': DateTime.now().toIso8601String(),
      });
      if (interactions.length > 100) interactions.removeAt(0);
    });
  }

  Future<void> renamePet(String name) {
    final cleanName = name.trim();
    if (cleanName.isEmpty || cleanName.length > 24) {
      throw ArgumentError('El nombre debe tener entre 1 y 24 caracteres.');
    }
    return _update<void>((state) {
      (state['pet'] as Map<String, dynamic>)['name'] = cleanName;
    });
  }

  Future<List<Map<String, dynamic>>> completions(DateTime from) async {
    final state = await _readState();
    final start = _dateKey(from);
    return (state['completions'] as List<dynamic>)
        .where((row) => ((row as Map)['completed_on'] as String).compareTo(start) >= 0)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList()
      ..sort((left, right) => (left['completed_on'] as String).compareTo(right['completed_on'] as String));
  }

  Future<void> updateTutorial(int step) => _update<void>((state) {
        state['tutorial_step'] = step.clamp(0, 5);
      });

  Future<int> tutorialStep() async {
    final state = await _readState();
    return (state['tutorial_step'] as num).toInt();
  }

  Future<void> updateDisplayName(String name) {
    final cleanName = name.trim();
    if (cleanName.length > 60) throw ArgumentError('El nombre no puede superar 60 caracteres.');
    return _update<void>((state) {
      (state['profile'] as Map<String, dynamic>)['display_name'] = cleanName;
    });
  }

  Future<void> clearData() async {
    await _store.clear();
    _state = null;
  }

  String _newId() => 'habit-${DateTime.now().microsecondsSinceEpoch}-${_idSequence++}';

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}
