import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/habit_item.dart';
import '../services/storage_service.dart';
import 'wrapped_screen.dart';

class HabitsScreen extends StatefulWidget {
  const HabitsScreen({
    super.key,
    this.storage,
    this.wrappedButtonKey,
    this.onWrappedTapped,
  });

  final StorageService? storage;
  final GlobalKey? wrappedButtonKey;
  final VoidCallback? onWrappedTapped;

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  static const _goodTemplates = [
    ('Drink 2L Water', 'Stay hydrated'),
    ('Read 20 Mins', 'Daily learning'),
    ('Workout 30m', 'Move your body'),
    ('Sleep 8 Hours', 'Consistent rest'),
  ];

  static const _badTemplates = [
    ('No Doomscrolling', 'Protect your focus'),
    ('No Junk Food', 'Eat clean today'),
    ('No Late Caffeine', 'Better sleep'),
    ('No Snoozing', 'Wake up on first alarm'),
  ];

  late final StorageService _storage = widget.storage ?? StorageService();
  List<HabitItem> _habits = [];
  HabitKind _selectedVault = HabitKind.good;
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
    HapticFeedback.selectionClick();
    final today = DateTime.now();
    setState(() {
      _habits = _habits
          .map((h) => h.id == habit.id ? h.toggleForDate(today) : h)
          .toList();
    });
    await _save();
  }

  Future<void> _toggleSlipToday(HabitItem habit) async {
    HapticFeedback.mediumImpact();
    final today = DateTime.now();
    setState(() {
      _habits = _habits
          .map((h) => h.id == habit.id ? h.toggleSlipForDate(today) : h)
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

  Future<void> _openWrapped() async {
    widget.onWrappedTapped?.call();
    final todos = await _storage.loadTodos();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WrappedScreen(habits: _habits, todos: todos),
      ),
    );
  }

  Future<void> _openAddHabitSheet() async {
    final titleController = TextEditingController();
    final subtitleController = TextEditingController();
    var kind = _selectedVault;
    var durationPreset = HabitDurationPreset.thirtyDays;

    final created = await showModalBottomSheet<HabitItem>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final bottomInset = MediaQuery.of(context).viewInsets.bottom;
            final templates =
                kind == HabitKind.good ? _goodTemplates : _badTemplates;
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 4, 20, 24 + bottomInset),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Add to Habit Vault',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<HabitKind>(
                      segments: const [
                        ButtonSegment(
                          value: HabitKind.good,
                          icon: Icon(Icons.auto_awesome_rounded),
                          label: Text('Good Habit'),
                        ),
                        ButtonSegment(
                          value: HabitKind.bad,
                          icon: Icon(Icons.shield_rounded),
                          label: Text('Bad Habit'),
                        ),
                      ],
                      selected: {kind},
                      onSelectionChanged: (sel) {
                        setModalState(() => kind = sel.first);
                      },
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Quick Vault Templates',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final tpl in templates)
                          ActionChip(
                            label: Text(tpl.$1),
                            onPressed: () {
                              titleController.text = tpl.$1;
                              subtitleController.text = tpl.$2;
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: titleController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: kind == HabitKind.good
                            ? 'Good habit name'
                            : 'Bad habit to avoid',
                        border: const OutlineInputBorder(),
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
                    const SizedBox(height: 14),
                    Text(
                      'Challenge Limit',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final preset in HabitDurationPreset.values)
                          ChoiceChip(
                            label: Text(switch (preset) {
                              HabitDurationPreset.sevenDays => '7 Days',
                              HabitDurationPreset.thirtyDays => '30 Days',
                              HabitDurationPreset.ninetyDays => '90 Days',
                              HabitDurationPreset.forever => '∞ Forever',
                            }),
                            selected: durationPreset == preset,
                            onSelected: (_) =>
                                setModalState(() => durationPreset = preset),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () {
                          final title = titleController.text.trim();
                          if (title.isEmpty) return;
                          final now = DateTime.now();
                          Navigator.of(context).pop(
                            HabitItem(
                              id: now.microsecondsSinceEpoch.toString(),
                              title: title,
                              subtitle: subtitleController.text.trim(),
                              kind: kind,
                              createdAt: now,
                              expiresAt: HabitItem.expiryFromPreset(
                                durationPreset,
                                now,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Save to Vault'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (created != null) {
      setState(() {
        _selectedVault = created.kind;
        _habits.insert(0, created);
      });
      await _save();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final today = DateTime.now();
    final visible = _habits.where((h) => h.kind == _selectedVault).toList();
    final doneToday = visible.where((h) => h.isCompletedToday).length;
    final progress = visible.isEmpty ? 0.0 : doneToday / visible.length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'habits_fab',
        onPressed: _openAddHabitSheet,
        icon: const Icon(Icons.add_rounded),
        label: Text(
          _selectedVault == HabitKind.good ? 'Add Good' : 'Add Bad',
        ),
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
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 52,
                            height: 52,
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
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _selectedVault == HabitKind.good
                                      ? 'Good Habits Vault'
                                      : 'Bad Habits Vault',
                                  style: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  _selectedVault == HabitKind.good
                                      ? '$doneToday of ${visible.length} done today'
                                      : '$doneToday of ${visible.length} stayed clean today',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilledButton.tonalIcon(
                            key: widget.wrappedButtonKey,
                            onPressed: _openWrapped,
                            icon: const Icon(Icons.celebration_rounded, size: 18),
                            label: const Text('Wrapped'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<HabitKind>(
                      segments: const [
                        ButtonSegment(
                          value: HabitKind.good,
                          icon: Icon(Icons.auto_awesome_rounded),
                          label: Text('Good Vault'),
                        ),
                        ButtonSegment(
                          value: HabitKind.bad,
                          icon: Icon(Icons.shield_rounded),
                          label: Text('Bad Vault'),
                        ),
                      ],
                      selected: {_selectedVault},
                      onSelectionChanged: (sel) {
                        setState(() => _selectedVault = sel.first);
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: visible.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _selectedVault == HabitKind.good
                                      ? Icons.auto_awesome_rounded
                                      : Icons.shield_rounded,
                                  size: 48,
                                  color: scheme.primary.withValues(alpha: 0.6),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  _selectedVault == HabitKind.good
                                      ? 'Add good habits to build daily streaks!'
                                      : 'Add bad habits to track clean days vs slips!',
                                  textAlign: TextAlign.center,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.only(bottom: 88),
                            itemCount: visible.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final habit = visible[index];
                              final done = habit.isCompletedToday;
                              final slipped = habit.isSlippedToday;
                              final streak = habit.currentStreak(today);
                              final isBad = habit.kind == HabitKind.bad;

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
                                  color: slipped
                                      ? scheme.errorContainer
                                          .withValues(alpha: 0.4)
                                      : done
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
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    habit.subtitle.isNotEmpty
                                                        ? '${habit.subtitle} • ${habit.limitLabel(today)}'
                                                        : habit.limitLabel(today),
                                                    style: textTheme.bodySmall
                                                        ?.copyWith(
                                                      color: scheme
                                                          .onSurfaceVariant,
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
                                            const SizedBox(width: 6),
                                            if (isBad)
                                              IconButton.filledTonal(
                                                tooltip: 'Slipped today',
                                                style: IconButton.styleFrom(
                                                  backgroundColor: slipped
                                                      ? scheme.error
                                                      : scheme
                                                          .surfaceContainerHighest,
                                                  foregroundColor: slipped
                                                      ? scheme.onError
                                                      : scheme.onSurfaceVariant,
                                                ),
                                                onPressed: () =>
                                                    _toggleSlipToday(habit),
                                                icon: const Icon(
                                                  Icons.close_rounded,
                                                ),
                                              ),
                                            const SizedBox(width: 4),
                                            IconButton.filled(
                                              tooltip: isBad
                                                  ? 'Stayed clean today'
                                                  : 'Completed today',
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
        final slipped = habit.isSlippedOn(date);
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
                color: slipped
                    ? scheme.error
                    : done
                        ? scheme.primary
                        : scheme.surface.withValues(alpha: 0.8),
                border: isToday && !done && !slipped
                    ? Border.all(color: scheme.primary, width: 1.5)
                    : null,
              ),
              child: slipped
                  ? Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: scheme.onError,
                    )
                  : done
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
