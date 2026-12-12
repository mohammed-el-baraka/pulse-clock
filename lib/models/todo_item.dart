import 'dart:convert';

enum TodoPriority { low, normal, high }

class TodoItem {
  const TodoItem({
    required this.id,
    required this.title,
    this.note = '',
    this.isDone = false,
    this.priority = TodoPriority.normal,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String note;
  final bool isDone;
  final TodoPriority priority;
  final DateTime createdAt;

  TodoItem copyWith({
    String? id,
    String? title,
    String? note,
    bool? isDone,
    TodoPriority? priority,
    DateTime? createdAt,
  }) {
    return TodoItem(
      id: id ?? this.id,
      title: title ?? this.title,
      note: note ?? this.note,
      isDone: isDone ?? this.isDone,
      priority: priority ?? this.priority,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'note': note,
        'isDone': isDone,
        'priority': priority.name,
        'createdAt': createdAt.toIso8601String(),
      };

  factory TodoItem.fromMap(Map<String, dynamic> map) {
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
