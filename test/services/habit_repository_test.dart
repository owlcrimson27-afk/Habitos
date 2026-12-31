import 'package:auren/models/habit.dart';
import 'package:auren/services/habit_repository.dart';
import 'package:auren/services/local_state_store.dart';
import 'package:flutter_test/flutter_test.dart';

class MemoryLocalStateStore implements LocalStateStore {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String value) async {
    this.value = value;
  }

  @override
  Future<void> clear() async {
    value = null;
  }
}

void main() {
  late MemoryLocalStateStore store;
  late HabitRepository repository;

  setUp(() {
    store = MemoryLocalStateStore();
    repository = HabitRepository(store: store);
  });

  test('starts without an account and creates the local garden', () async {
    expect((await repository.profile())['total_xp'], 0);
    expect((await repository.trees()).map((tree) => tree['tree_key']), containsAll([
      'vitality',
      'wisdom',
      'serenity',
      'discipline',
      'faith',
    ]));
    expect((await repository.pet())['name'], 'Lumi');
    expect(store.value, isNull);
  });

  test('saves habits and awards progress only once per day', () async {
    await repository.saveHabit(
      title: 'Caminar',
      description: '',
      category: HabitCategory.physical,
      type: HabitType.build,
      frequency: 'daily',
      targetValue: 1,
      targetUnit: 'veces',
      daysOfWeek: const [1, 2, 3, 4, 5, 6, 7],
    );
    final habit = (await repository.habits()).single;

    expect(await repository.complete(habit.id), 15);
    expect(await repository.complete(habit.id), 0);
    expect((await repository.habits()).single.doneToday, isTrue);

    final reopenedRepository = HabitRepository(store: store);
    expect((await reopenedRepository.profile())['total_xp'], 15);
    expect((await reopenedRepository.pet())['experience'], 15);
    expect((await reopenedRepository.trees()).singleWhere((tree) => tree['tree_key'] == 'vitality')['growth_xp'], 15);
    expect(
      await reopenedRepository.completions(DateTime.now().subtract(const Duration(days: 1))),
      hasLength(1),
    );
  });

  test('clearing local data starts a fresh garden', () async {
    await repository.saveHabit(
      title: 'Leer',
      description: '',
      category: HabitCategory.intellectual,
      type: HabitType.build,
      frequency: 'daily',
      targetValue: 1,
      targetUnit: 'veces',
      daysOfWeek: const [1, 2, 3, 4, 5, 6, 7],
    );

    await repository.clearData();

    expect(await HabitRepository(store: store).habits(), isEmpty);
    expect((await HabitRepository(store: store).profile())['total_xp'], 0);
  });
}
