import 'package:shared_preferences/shared_preferences.dart';

import '../models/habit_item.dart';
import '../models/todo_item.dart';

class StorageService {
  static const _todosKey = 'pulse_clock_todos_v1';
  static const _habitsKey = 'pulse_clock_habits_v1';
  static const _darkModeKey = 'pulse_clock_dark_mode_v1';

  Future<List<TodoItem>> loadTodos() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_todosKey);
    if (raw == null || raw.isEmpty) return [];
    return TodoItem.decodeList(raw);
  }

  Future<void> saveTodos(List<TodoItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_todosKey, TodoItem.encodeList(items));
  }

  Future<List<HabitItem>> loadHabits() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_habitsKey);
    if (raw == null || raw.isEmpty) return [];
    return HabitItem.decodeList(raw);
  }

  Future<void> saveHabits(List<HabitItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_habitsKey, HabitItem.encodeList(items));
  }

  Future<bool?> loadDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey(_darkModeKey)) return null;
    return prefs.getBool(_darkModeKey);
  }

  Future<void> saveDarkMode(bool isDark) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_darkModeKey, isDark);
  }
}
