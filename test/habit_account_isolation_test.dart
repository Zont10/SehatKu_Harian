import 'package:flutter_test/flutter_test.dart';
import 'package:sehatku_harian/models/habit.dart';
import 'package:sehatku_harian/providers/habit_provider.dart';
import 'package:sehatku_harian/repositories/habit_store.dart';

void main() {
  test('habit provider isolates habits between accounts', () async {
    final localStore = InMemoryHabitStore();
    final provider = HabitProvider(
      localStore: localStore,
      remoteStore: EmptyHabitRemoteStore(),
    );

    await provider.loadHabits('user-a');
    await provider.addHabit(name: 'Minum air', target: 8, unit: 'gelas');

    expect(provider.habits.map((habit) => habit.name), ['Minum air']);
    expect(localStore.userIdsForHabit('Minum air'), ['user-a']);

    await provider.loadHabits('user-b');
    expect(provider.habits, isEmpty);

    await provider.addHabit(name: 'Jalan kaki', target: 30, unit: 'menit');
    expect(provider.habits.map((habit) => habit.name), ['Jalan kaki']);
    expect(localStore.userIdsForHabit('Jalan kaki'), ['user-b']);

    await provider.loadHabits('user-a');
    expect(provider.habits.map((habit) => habit.name), ['Minum air']);
  });
}

class InMemoryHabitStore implements HabitLocalStore {
  final Map<String, List<Habit>> _habitsByUser = {};
  int _nextId = 1;

  @override
  Future<void> claimLegacyHabits(String userId) async {}

  @override
  Future<List<Habit>> getHabits(String userId) async =>
      List<Habit>.from(_habitsByUser[userId] ?? const []);

  @override
  Future<int> insertHabit(String userId, Habit habit) async {
    final id = _nextId++;
    (_habitsByUser[userId] ??= []).add(habit.copyWith(id: id, userId: userId));
    return id;
  }

  @override
  Future<int> updateHabit(String userId, Habit habit) async {
    final habits = _habitsByUser[userId] ?? [];
    final index = habits.indexWhere((item) => item.id == habit.id);
    if (index == -1) return 0;
    habits[index] = habit.copyWith(userId: userId);
    return 1;
  }

  @override
  Future<int> deleteHabit(String userId, int id) async {
    final habits = _habitsByUser[userId] ?? [];
    final before = habits.length;
    habits.removeWhere((habit) => habit.id == id);
    return before - habits.length;
  }

  @override
  Future<void> addProgress(String userId, int id, double amount) async {
    final habits = _habitsByUser[userId] ?? [];
    final index = habits.indexWhere((habit) => habit.id == id);
    if (index == -1) throw StateError('Habit not found');
    final habit = habits[index];
    habits[index] = habit.copyWith(progress: habit.progress + amount);
  }

  List<String> userIdsForHabit(String name) => [
    for (final entry in _habitsByUser.entries)
      if (entry.value.any((habit) => habit.name == name)) entry.key,
  ];
}

class EmptyHabitRemoteStore implements HabitRemoteStore {
  @override
  Future<List<Habit>> fetchHabits(String userId) async => const [];

  @override
  Future<void> syncHabit(String userId, Habit habit) async {}

  @override
  Future<void> deleteHabit(String userId, int id) async {}
}
