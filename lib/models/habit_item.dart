import 'dart:convert';

class HabitItem {
  const HabitItem({
    required this.id,
    required this.title,
    this.subtitle = '',
    this.completedDays = const [],
    required this.createdAt,
  });

  final String id;
  final String title;
  final String subtitle;
  /// ISO date strings in `YYYY-MM-DD` format.
  final List<String> completedDays;
  final DateTime createdAt;

  static String dayKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  bool isCompletedOn(DateTime date) => completedDays.contains(dayKey(date));

  bool get isCompletedToday => isCompletedOn(DateTime.now());

  /// Computes consecutive days completed ending today (or yesterday if today is not yet done).
  int currentStreak([DateTime? reference]) {
    final now = reference ?? DateTime.now();
    var cursor = DateTime(now.year, now.month, now.day);
    final set = completedDays.toSet();

    if (!set.contains(dayKey(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (!set.contains(dayKey(cursor))) return 0;
    }

    var streak = 0;
    while (set.contains(dayKey(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  HabitItem toggleForDate(DateTime date) {
    final key = dayKey(date);
    final next = List<String>.from(completedDays);
    if (next.contains(key)) {
      next.remove(key);
    } else {
      next.add(key);
    }
    return copyWith(completedDays: next);
  }

  HabitItem copyWith({
    String? id,
    String? title,
    String? subtitle,
    List<String>? completedDays,
    DateTime? createdAt,
  }) {
    return HabitItem(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      completedDays: completedDays ?? this.completedDays,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'completedDays': completedDays,
        'createdAt': createdAt.toIso8601String(),
      };

  factory HabitItem.fromMap(Map<String, dynamic> map) {
    return HabitItem(
      id: map['id'] as String,
      title: map['title'] as String,
      subtitle: (map['subtitle'] as String?) ?? '',
      completedDays: List<String>.from(
        (map['completedDays'] as List<dynamic>?) ?? const [],
      ),
      createdAt: DateTime.tryParse((map['createdAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  static String encodeList(List<HabitItem> items) =>
      jsonEncode(items.map((e) => e.toMap()).toList());

  static List<HabitItem> decodeList(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => HabitItem.fromMap(e as Map<String, dynamic>))
        .toList();
  }
}
