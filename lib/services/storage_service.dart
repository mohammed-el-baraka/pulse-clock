import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';
import '../models/habit_item.dart';
import '../models/todo_item.dart';

class TimerStateSnapshot {
  const TimerStateSnapshot({
    required this.totalSeconds,
    required this.endTimeMillis,
  });

  final int totalSeconds;
  final int? endTimeMillis;
}

class StorageService {
  static const _todosKey = 'pulse_clock_todos_v1';
  static const _habitsKey = 'pulse_clock_habits_v1';
  static const _darkModeKey = 'pulse_clock_dark_mode_v1';
  static const _onboardingKey = 'pulse_clock_onboarding_seen_v1';
  static const _timerTotalKey = 'pulse_clock_timer_total_v1';
  static const _timerEndKey = 'pulse_clock_timer_end_v1';
  static const _alarmSoundKey = 'pulse_clock_alarm_sound_v1';
  static const _vibrationEnabledKey = 'pulse_clock_vibration_enabled_v1';
  static const _vibrationPatternKey = 'pulse_clock_vibration_pattern_v1';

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

  Future<bool> hasSeenOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_onboardingKey) ?? false;
  }

  Future<void> setOnboardingSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingKey, true);
  }

  Future<TimerStateSnapshot?> loadTimerState() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey(_timerTotalKey)) return null;
    return TimerStateSnapshot(
      totalSeconds: prefs.getInt(_timerTotalKey) ?? 300,
      endTimeMillis: prefs.getInt(_timerEndKey),
    );
  }

  Future<void> saveTimerState({
    required int totalSeconds,
    int? endTimeMillis,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_timerTotalKey, totalSeconds);
    if (endTimeMillis == null) {
      await prefs.remove(_timerEndKey);
    } else {
      await prefs.setInt(_timerEndKey, endTimeMillis);
    }
  }

  Future<AppSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final alarm = prefs.getBool(_alarmSoundKey) ?? true;
    final vib = prefs.getBool(_vibrationEnabledKey) ?? true;
    final rawPattern = prefs.getString(_vibrationPatternKey);
    final pattern = VibrationPattern.values.firstWhere(
      (p) => p.name == rawPattern,
      orElse: () => VibrationPattern.strong,
    );
    return AppSettings(
      alarmSoundEnabled: alarm,
      vibrationEnabled: vib,
      vibrationPattern: pattern,
    );
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_alarmSoundKey, settings.alarmSoundEnabled);
    await prefs.setBool(_vibrationEnabledKey, settings.vibrationEnabled);
    await prefs.setString(_vibrationPatternKey, settings.vibrationPattern.name);
  }
}
