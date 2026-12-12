import 'dart:convert';

enum TodoPriority { low, normal, high }

enum TodoDurationPreset { today, week, month, forever }

class TodoItem {
  const TodoItem({
    required this.id,
    required this.title,
    this.note = '',
    this.isDone = false,
    this.priority = TodoPriority.normal,
    required this.createdAt,
    this.expiresAt,
  });

  final String id;
  final String title;
  final String note;
  final bool isDone;
  final TodoPriority priority;
  final DateTime createdAt;

  /// Null means "Forever" (no expiration limit).
  final DateTime? expiresAt;

  bool isExpired([DateTime? reference]) {
    final limit = expiresAt;
    if (limit == null || isDone) return false;
    return (reference ?? DateTime.now()).isAfter(limit);
  }

  String limitLabel([DateTime? reference]) {
    final limit = expiresAt;
    if (limit == null) return 'Forever';
    final diff = limit.difference(reference ?? DateTime.now());
    if (diff.isNegative) return isDone ? 'Completed' : 'Expired';
    if (diff.inDays >= 1) return '${diff.inDays}d left';
    if (diff.inHours >= 1) return '${diff.inHours}h left';
    return '${diff.inMinutes.clamp(1, 59)}m left';
  }

  static DateTime? expiryFromPreset(
    TodoDurationPreset preset, [
    DateTime? from,
  ]) {
    final base = from ?? DateTime.now();
    return switch (preset) {
      TodoDurationPreset.today => base.add(const Duration(hours: 24)),
      TodoDurationPreset.week => base.add(const Duration(days: 7)),
      TodoDurationPreset.month => base.add(const Duration(days: 30)),
      TodoDurationPreset.forever => null,
    };
  }

  TodoItem copyWith({
    String? id,
    String? title,
    String? note,
    bool? isDone,
    TodoPriority? priority,
    DateTime? createdAt,
    DateTime? expiresAt,
    bool clearExpiry = false,
  }) {
    return TodoItem(
      id: id ?? this.id,
      title: title ?? this.title,
      note: note ?? this.note,
      isDone: isDone ?? this.isDone,
      priority: priority ?? this.priority,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: clearExpiry ? null : (expiresAt ?? this.expiresAt),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'note': note,
        'isDone': isDone,
        'priority': priority.name,
        'createdAt': createdAt.toIso8601String(),
        if (expiresAt != null) 'expiresAt': expiresAt!.toIso8601String(),
      };

  factory TodoItem.fromMap(Map<String, dynamic> map) {
    final rawExpiry = map['expiresAt'] as String?;
    return TodoItem(
      id: map['id'] as String,
      title: map['title'] as String,
      note: (map['note'] as String?) ?? '',
      isDone: (map['isDone'] as bool?) ?? false,
      priority: TodoPriority.values.firstWhere(
        (p) => p.name == map['priority'],
        orElse: () => TodoPriority.normal,
      ),
      createdAt: DateTime.tryParse((map['createdAt'] as String?) ?? '') ??
          DateTime.now(),
      expiresAt: rawExpiry != null ? DateTime.tryParse(rawExpiry) : null,
    );
  }

  static String encodeList(List<TodoItem> items) =>
      jsonEncode(items.map((e) => e.toMap()).toList());

  static List<TodoItem> decodeList(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => TodoItem.fromMap(e as Map<String, dynamic>))
        .toList();
  }
}
