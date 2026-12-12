import 'dart:ui' show Size;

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
    test('TodoItem supports time limits and Forever', () {
      final now = DateTime(2026, 12, 12, 10);
      final timed = TodoItem(
        id: '1',
        title: 'Finish report',
        createdAt: now,
        expiresAt: TodoItem.expiryFromPreset(TodoDurationPreset.today, now),
      );
      final forever = TodoItem(
        id: '2',
        title: 'Long-term goal',
        createdAt: now,
      );

      expect(timed.isExpired(now.add(const Duration(hours: 12))), isFalse);
      expect(timed.isExpired(now.add(const Duration(hours: 25))), isTrue);
      expect(forever.isExpired(now.add(const Duration(days: 365))), isFalse);
      expect(forever.limitLabel(now), 'Forever');
    });

    test('HabitItem supports Good and Bad vaults with slips and streaks', () {
      final today = DateTime(2026, 12, 12);
      final badHabit = HabitItem(
        id: 'b1',
        title: 'No Doomscrolling',
        kind: HabitKind.bad,
        completedDays: [
          HabitItem.dayKey(today),
          HabitItem.dayKey(today.subtract(const Duration(days: 1))),
        ],
        slippedDays: [
          HabitItem.dayKey(today.subtract(const Duration(days: 2))),
        ],
        createdAt: today,
      );
      expect(badHabit.currentStreak(today), 2);
      expect(badHabit.completionsInYear(2026), 2);
      expect(badHabit.slipsInYear(2026), 1);

      final toggledSlip = badHabit.toggleSlipForDate(today);
      expect(toggledSlip.isSlippedOn(today), isTrue);
      expect(toggledSlip.isCompletedOn(today), isFalse);
    });
  });

  testWidgets(
      'Interactive coach-mark tour requires clicking each feature button',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const PulseClockApp());
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('1 of 5'), findsOneWidget);
    expect(find.text('Background Timer'), findsOneWidget);

    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('2 of 5'), findsOneWidget);
    await tester.tap(find.text('Stopwatch'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('3 of 5'), findsOneWidget);
    await tester.tap(find.text('To-Dos'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('4 of 5'), findsOneWidget);
    await tester.tap(find.text('Habits'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('5 of 5'), findsOneWidget);
    await tester.tap(find.text('Wrapped'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Fresh Starter'), findsOneWidget);
  });
}
