import 'package:material_ui/material_ui.dart';

import '../models/habit_item.dart';
import '../models/todo_item.dart';

class WrappedScreen extends StatelessWidget {
  const WrappedScreen({
    super.key,
    required this.habits,
    required this.todos,
  });

  final List<HabitItem> habits;
  final List<TodoItem> todos;

  @override
  Widget build(BuildContext context) {
    final year = DateTime.now().year;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final goodHabits = habits.where((h) => h.kind == HabitKind.good).toList();
    final badHabits = habits.where((h) => h.kind == HabitKind.bad).toList();

    final goodCheckIns = goodHabits.fold<int>(
      0,
      (sum, h) => sum + h.completionsInYear(year),
    );
    final cleanDays = badHabits.fold<int>(
      0,
      (sum, h) => sum + h.completionsInYear(year),
    );
    final slips = badHabits.fold<int>(
      0,
      (sum, h) => sum + h.slipsInYear(year),
    );
    final totalPositive = goodCheckIns + cleanDays;

    HabitItem? topGood;
    for (final h in goodHabits) {
      if (topGood == null ||
          h.completionsInYear(year) > topGood.completionsInYear(year)) {
        topGood = h;
      }
    }

    var bestStreak = 0;
    for (final h in habits) {
      final s = h.currentStreak();
      if (s > bestStreak) bestStreak = s;
    }

    final todosDone = todos.where((t) => t.isDone).length;
    final todoRate = todos.isEmpty ? 0 : ((todosDone / todos.length) * 100).round();

    final persona = switch (totalPositive) {
      >= 100 => 'Unstoppable Force',
      >= 40 => 'Steady Builder',
      >= 10 => 'Rising Star',
      _ => 'Fresh Starter',
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '$year Wrapped',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: LinearGradient(
                colors: [
                  scheme.primary,
                  scheme.tertiary,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Chip(
                  label: Text('$year Year in Review'),
                  backgroundColor: scheme.surface.withValues(alpha: 0.9),
                  side: BorderSide.none,
                ),
                const SizedBox(height: 16),
                Text(
                  persona,
                  style: textTheme.headlineMedium?.copyWith(
                    color: scheme.onPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$totalPositive total positive habit check-ins recorded in $year.',
                  style: textTheme.bodyLarge?.copyWith(
                    color: scheme.onPrimary.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.check_circle_rounded,
                  label: 'Good Habits',
                  value: '$goodCheckIns',
                  subtitle: '${goodHabits.length} tracked',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  icon: Icons.shield_rounded,
                  label: 'Clean Days',
                  value: '$cleanDays',
                  subtitle: '$slips slips logged',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.local_fire_department_rounded,
                  label: 'Best Streak',
                  value: '$bestStreak d',
                  subtitle: 'Current active best',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  icon: Icons.task_alt_rounded,
                  label: 'To-Dos Done',
                  value: '$todosDone',
                  subtitle: '$todoRate% completion',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (topGood != null)
            Card(
              elevation: 0,
              color: scheme.primaryContainer.withValues(alpha: 0.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: CircleAvatar(
                  backgroundColor: scheme.primary,
                  foregroundColor: scheme.onPrimary,
                  child: const Icon(Icons.emoji_events_rounded),
                ),
                title: const Text('Top Good Habit'),
                subtitle: Text(
                  '${topGood.title} • ${topGood.completionsInYear(year)} days in $year',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          if (habits.isEmpty && todos.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Center(
                child: Text(
                  'Start tracking Good & Bad habits to unlock richer stats!',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
  });

  final IconData icon;
  final String label;
  final String value;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Card(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: scheme.primary),
            const SizedBox(height: 10),
            Text(
              value,
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            Text(
              subtitle,
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
