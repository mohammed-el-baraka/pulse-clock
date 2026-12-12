import 'package:material_ui/material_ui.dart';

import '../models/habit_item.dart';
import '../services/storage_service.dart';

class HabitsScreen extends StatefulWidget {
  const HabitsScreen({super.key, this.storage});

  final StorageService? storage;

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  late final StorageService _storage = widget.storage ?? StorageService();
  List<HabitItem> _habits = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final loaded = await _storage.loadHabits();
    if (!mounted) return;
    setState(() {
      _habits = loaded;
      _loading = false;
    });
  }

  Future<void> _save() async {
    await _storage.saveHabits(_habits);
  }

  Future<void> _toggleToday(HabitItem habit) async {
    final today = DateTime.now();
    setState(() {
      _habits = _habits
          .map((h) => h.id == habit.id ? h.toggleForDate(today) : h)
          .toList();
    });
    await _save();
  }

  Future<void> _deleteHabit(HabitItem habit) async {
    setState(() {
      _habits = _habits.where((h) => h.id != habit.id).toList();
    });
    await _save();
  }

  Future<void> _openAddHabitSheet() async {
    final titleController = TextEditingController();
    final subtitleController = TextEditingController();

    final created = await showModalBottomSheet<HabitItem>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        final bottomInset = MediaQuery.of(context).viewInsets.bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 4, 20, 24 + bottomInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'New Habit',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: titleController,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Habit name (e.g. Drink 2L water)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: subtitleController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Goal or cue (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    final title = titleController.text.trim();
                    if (title.isEmpty) return;
                    Navigator.of(context).pop(
                      HabitItem(
                        id: DateTime.now().microsecondsSinceEpoch.toString(),
                        title: title,
                        subtitle: subtitleController.text.trim(),
                        createdAt: DateTime.now(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.auto_awesome_rounded),
                  label: const Text('Create Habit'),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (created != null) {
      setState(() => _habits.insert(0, created));
      await _save();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final today = DateTime.now();
    final doneToday = _habits.where((h) => h.isCompletedToday).length;
    final progress = _habits.isEmpty ? 0.0 : doneToday / _habits.length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddHabitSheet,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Habit'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Column(
                children: [
                  Card(
                    elevation: 0,
                    color: scheme.primaryContainer.withValues(alpha: 0.45),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 54,
                            height: 54,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                CircularProgressIndicator(
                                  value: progress,
                                  strokeWidth: 6,
                                  strokeCap: StrokeCap.round,
                                  backgroundColor: scheme.surface,
                                ),
                                Text(
                                  '${(progress * 100).round()}%',
                                  style: textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Daily Habits',
                                  style: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$doneToday of ${_habits.length} completed today',
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: _habits.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 48,
                                  color: scheme.primary.withValues(alpha: 0.6),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Build your routine. Tap Add Habit!',
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.only(bottom: 88),
                            itemCount: _habits.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final habit = _habits[index];
                              final done = habit.isCompletedToday;
                              final streak = habit.currentStreak(today);

                              return Dismissible(
                                key: ValueKey(habit.id),
                                direction: DismissDirection.endToStart,
                                onDismissed: (_) => _deleteHabit(habit),
                                background: Container(
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 20),
                                  decoration: BoxDecoration(
                                    color: scheme.errorContainer,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Icon(
                                    Icons.delete_outline_rounded,
                                    color: scheme.onErrorContainer,
                                  ),
                                ),
                                child: Card(
                                  elevation: 0,
                                  color: done
                                      ? scheme.primaryContainer
                                          .withValues(alpha: 0.55)
                                      : scheme.surfaceContainerLow,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    habit.title,
                                                    style: textTheme.titleMedium
                                                        ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                  if (habit
                                                      .subtitle.isNotEmpty)
                                                    Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                        top: 2,
                                                      ),
                                                      child: Text(
                                                        habit.subtitle,
                                                        style: textTheme
                                                            .bodySmall
                                                            ?.copyWith(
                                                          color: scheme
                                                              .onSurfaceVariant,
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: scheme.surface,
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons
                                                        .local_fire_department_rounded,
                                                    size: 16,
                                                    color: streak > 0
                                                        ? scheme.primary
                                                        : scheme
                                                            .onSurfaceVariant,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    '$streak d',
                                                    style: textTheme.labelMedium
                                                        ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            IconButton.filled(
                                              style: IconButton.styleFrom(
                                                backgroundColor: done
                                                    ? scheme.primary
                                                    : scheme
                                                        .surfaceContainerHighest,
                                                foregroundColor: done
                                                    ? scheme.onPrimary
                                                    : scheme.onSurfaceVariant,
                                              ),
                                              onPressed: () =>
                                                  _toggleToday(habit),
                                              icon: Icon(
                                                done
                                                    ? Icons.check_rounded
                                                    : Icons.circle_outlined,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        _SevenDayStrip(
                                          habit: habit,
                                          today: today,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _SevenDayStrip extends StatelessWidget {
  const _SevenDayStrip({required this.habit, required this.today});

  final HabitItem habit;
  final DateTime today;

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(7, (i) {
        final date = today.subtract(Duration(days: 6 - i));
        final done = habit.isCompletedOn(date);
        final isToday = i == 6;

        return Column(
          children: [
            Text(
              _letters[date.weekday - 1],
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color:
                        isToday ? scheme.primary : scheme.onSurfaceVariant,
                    fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                  ),
            ),
            const SizedBox(height: 4),
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done
                    ? scheme.primary
                    : scheme.surface.withValues(alpha: 0.8),
                border: isToday && !done
                    ? Border.all(color: scheme.primary, width: 1.5)
                    : null,
              ),
              child: done
                  ? Icon(
                      Icons.check_rounded,
                      size: 14,
                      color: scheme.onPrimary,
                    )
                  : null,
            ),
          ],
        );
      }),
    );
  }
}
