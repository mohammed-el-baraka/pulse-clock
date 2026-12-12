import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/todo_item.dart';
import '../services/storage_service.dart';

enum _TodoFilter { all, active, done, expired }

class TodosScreen extends StatefulWidget {
  const TodosScreen({super.key, this.storage});

  final StorageService? storage;

  @override
  State<TodosScreen> createState() => _TodosScreenState();
}

class _TodosScreenState extends State<TodosScreen> {
  late final StorageService _storage = widget.storage ?? StorageService();
  List<TodoItem> _todos = [];
  _TodoFilter _filter = _TodoFilter.all;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final loaded = await _storage.loadTodos();
    if (!mounted) return;
    setState(() {
      _todos = loaded;
      _loading = false;
    });
  }

  Future<void> _save() async {
    await _storage.saveTodos(_todos);
  }

  Future<void> _toggleTodo(TodoItem item) async {
    HapticFeedback.selectionClick();
    setState(() {
      _todos = _todos
          .map((t) => t.id == item.id ? t.copyWith(isDone: !t.isDone) : t)
          .toList();
    });
    await _save();
  }

  Future<void> _deleteTodo(TodoItem item) async {
    setState(() {
      _todos = _todos.where((t) => t.id != item.id).toList();
    });
    await _save();
  }

  Future<void> _clearCompletedOrExpired() async {
    final now = DateTime.now();
    setState(() {
      _todos = _todos
          .where((t) => !t.isDone && !t.isExpired(now))
          .toList();
    });
    await _save();
  }

  Future<void> _openAddTodoSheet() async {
    final titleController = TextEditingController();
    final noteController = TextEditingController();
    var priority = TodoPriority.normal;
    var durationPreset = TodoDurationPreset.today;

    final created = await showModalBottomSheet<TodoItem>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final bottomInset = MediaQuery.of(context).viewInsets.bottom;
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 4, 20, 24 + bottomInset),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'New To-Do',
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
                        labelText: 'What needs to get done?',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: noteController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Notes (optional)',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Time Limit',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final preset in TodoDurationPreset.values)
                          ChoiceChip(
                            label: Text(switch (preset) {
                              TodoDurationPreset.today => '24 Hours',
                              TodoDurationPreset.week => '7 Days',
                              TodoDurationPreset.month => '30 Days',
                              TodoDurationPreset.forever => '∞ Forever',
                            }),
                            selected: durationPreset == preset,
                            onSelected: (_) =>
                                setModalState(() => durationPreset = preset),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Priority',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<TodoPriority>(
                      segments: const [
                        ButtonSegment(
                          value: TodoPriority.low,
                          label: Text('Low'),
                        ),
                        ButtonSegment(
                          value: TodoPriority.normal,
                          label: Text('Normal'),
                        ),
                        ButtonSegment(
                          value: TodoPriority.high,
                          label: Text('High'),
                        ),
                      ],
                      selected: {priority},
                      onSelectionChanged: (selection) {
                        setModalState(() => priority = selection.first);
                      },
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
                            TodoItem(
                              id: now.microsecondsSinceEpoch.toString(),
                              title: title,
                              note: noteController.text.trim(),
                              priority: priority,
                              createdAt: now,
                              expiresAt:
                                  TodoItem.expiryFromPreset(durationPreset, now),
                            ),
                          );
                        },
                        icon: const Icon(Icons.add_task_rounded),
                        label: const Text('Add To-Do'),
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
      setState(() => _todos.insert(0, created));
      await _save();
    }
  }

  List<TodoItem> get _filteredTodos {
    final now = DateTime.now();
    switch (_filter) {
      case _TodoFilter.all:
        return _todos.where((t) => !t.isExpired(now)).toList();
      case _TodoFilter.active:
        return _todos.where((t) => !t.isDone && !t.isExpired(now)).toList();
      case _TodoFilter.done:
        return _todos.where((t) => t.isDone).toList();
      case _TodoFilter.expired:
        return _todos.where((t) => t.isExpired(now)).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final now = DateTime.now();
    final activePool = _todos.where((t) => !t.isExpired(now)).toList();
    final completedCount = activePool.where((t) => t.isDone).length;
    final expiredCount = _todos.where((t) => t.isExpired(now)).length;
    final progress =
        activePool.isEmpty ? 0.0 : completedCount / activePool.length;
    final items = _filteredTodos;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'todos_fab',
        onPressed: _openAddTodoSheet,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add To-Do'),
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Today’s Tasks',
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '$completedCount / ${activePool.length}',
                                style: textTheme.titleSmall?.copyWith(
                                  color: scheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 8,
                              backgroundColor: scheme.surface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final filter in _TodoFilter.values)
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: FilterChip(
                                    label: Text(switch (filter) {
                                      _TodoFilter.all => 'All',
                                      _TodoFilter.active => 'Active',
                                      _TodoFilter.done => 'Done',
                                      _TodoFilter.expired =>
                                        'Expired ($expiredCount)',
                                    }),
                                    selected: _filter == filter,
                                    onSelected: (_) =>
                                        setState(() => _filter = filter),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (completedCount > 0 || expiredCount > 0)
                        TextButton(
                          onPressed: _clearCompletedOrExpired,
                          child: const Text('Clean up'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: items.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.checklist_rounded,
                                  size: 48,
                                  color: scheme.primary.withValues(alpha: 0.6),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  _todos.isEmpty
                                      ? 'No to-dos yet. Tap Add To-Do!'
                                      : 'No tasks match this filter',
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.only(bottom: 88),
                            itemCount: items.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final item = items[index];
                              final expired = item.isExpired(now);
                              return Dismissible(
                                key: ValueKey(item.id),
                                direction: DismissDirection.endToStart,
                                onDismissed: (_) => _deleteTodo(item),
                                background: Container(
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 20),
                                  decoration: BoxDecoration(
                                    color: scheme.errorContainer,
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: Icon(
                                    Icons.delete_outline_rounded,
                                    color: scheme.onErrorContainer,
                                  ),
                                ),
                                child: Card(
                                  elevation: 0,
                                  color: scheme.surfaceContainerLow,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    leading: Checkbox(
                                      value: item.isDone,
                                      onChanged: (_) => _toggleTodo(item),
                                      shape: const CircleBorder(),
                                    ),
                                    title: Text(
                                      item.title,
                                      style: textTheme.titleMedium?.copyWith(
                                        decoration: item.isDone
                                            ? TextDecoration.lineThrough
                                            : null,
                                        color: item.isDone || expired
                                            ? scheme.onSurfaceVariant
                                            : null,
                                      ),
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (item.note.isNotEmpty)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: 4,
                                            ),
                                            child: Text(item.note),
                                          ),
                                        Row(
                                          children: [
                                            Icon(
                                              item.expiresAt == null
                                                  ? Icons.all_inclusive_rounded
                                                  : Icons.timelapse_rounded,
                                              size: 14,
                                              color: expired
                                                  ? scheme.error
                                                  : scheme.primary,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              item.limitLabel(now),
                                              style:
                                                  textTheme.labelSmall?.copyWith(
                                                color: expired
                                                    ? scheme.error
                                                    : scheme.onSurfaceVariant,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    trailing: _PriorityBadge(
                                      priority: item.priority,
                                    ),
                                    onTap: () => _toggleTodo(item),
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

class _PriorityBadge extends StatelessWidget {
  const _PriorityBadge({required this.priority});

  final TodoPriority priority;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (label, bg, fg) = switch (priority) {
      TodoPriority.high => (
          'High',
          scheme.errorContainer,
          scheme.onErrorContainer,
        ),
      TodoPriority.normal => (
          'Normal',
          scheme.primaryContainer,
          scheme.onPrimaryContainer,
        ),
      TodoPriority.low => (
          'Low',
          scheme.surfaceContainerHighest,
          scheme.onSurfaceVariant,
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
