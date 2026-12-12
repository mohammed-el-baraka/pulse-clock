import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:pulse_clock/main.dart';
import 'package:pulse_clock/models/habit_item.dart';
import 'package:pulse_clock/models/todo_item.dart';
import 'package:pulse_clock/utils/time_formatters.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Time formatters', () {
    test('formatCountdown formats minutes and hours properly', () {
      expect(formatCountdown(const Duration(seconds: 65)), '01:05');
      expect(
        formatCountdown(const Duration(hours: 1, minutes: 2, seconds: 3)),
        '01:02:03',
      );
    });

    test('formatStopwatch formats centiseconds properly', () {
      expect(
        formatStopwatch(const Duration(minutes: 2, seconds: 5, milliseconds: 430)),
        '02:05.43',
      );
    });
  });

  group('Models', () {
    test('TodoItem round-trips through JSON', () {
      final items = [
        TodoItem(
          id: '1',
          title: 'Ship app',
          note: 'Prepare Play Store release',
          priority: TodoPriority.high,
          createdAt: DateTime(2026, 12, 12),
        ),
      ];
      final decoded = TodoItem.decodeList(TodoItem.encodeList(items));
      expect(decoded.length, 1);
      expect(decoded.first.title, 'Ship app');
      expect(decoded.first.priority, TodoPriority.high);
    });

    test('HabitItem calculates consecutive streak', () {
      final today = DateTime(2026, 12, 12);
      final habit = HabitItem(
        id: 'h1',
        title: 'Read 20 mins',
        completedDays: [
          HabitItem.dayKey(today),
          HabitItem.dayKey(today.subtract(const Duration(days: 1))),
          HabitItem.dayKey(today.subtract(const Duration(days: 2))),
        ],
        createdAt: today,
      );
      expect(habit.currentStreak(today), 3);
      expect(habit.isCompletedOn(today), isTrue);
    });
  });

  testWidgets('Navigates across all 4 Material 3 tabs', (tester) async {
    await tester.pumpWidget(const PulseClockApp());
    await tester.pumpAndSettle();

    expect(find.text('Timer'), findsWidgets);
    expect(find.text('05:00'), findsOneWidget);

    await tester.tap(find.text('Stopwatch'));
    await tester.pumpAndSettle();
    expect(find.text('00:00.00'), findsOneWidget);

    await tester.tap(find.text('To-Dos'));
    await tester.pumpAndSettle();
    expect(find.text('Today’s Tasks'), findsOneWidget);

    await tester.tap(find.text('Habits'));
    await tester.pumpAndSettle();
    expect(find.text('Daily Habits'), findsOneWidget);
  });
}
