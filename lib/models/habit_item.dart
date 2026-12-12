import 'dart:convert';

enum HabitKind { good, bad }

enum HabitDurationPreset { sevenDays, thirtyDays, ninetyDays, forever }

class HabitItem {
  const HabitItem({
    required this.id,
    required this.title,
    this.subtitle = '',
    this.kind = HabitKind.good,
    this.completedDays = const [],
    this.slippedDays = const [],
    required this.createdAt,
    this.expiresAt,
  });

  final String id;
  final String title;
  final String subtitle;
  final HabitKind kind;

  /// ISO date strings in `YYYY-MM-DD` format (done for good habits, stayed clean for bad habits).
  final List<String> completedDays;

  /// ISO date strings in `YYYY-MM-DD` format when a bad habit occurred (or missed).
  final List<String> slippedDays;
  final DateTime createdAt;

  /// Null means "Forever" (no expiration limit).
  final DateTime? expiresAt;

  static String dayKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime? expiryFromPreset(
    HabitDurationPreset preset, [
    DateTime? from,
  ]) {
    final base = from ?? DateTime.now();
    return switch (preset) {
      HabitDurationPreset.sevenDays => base.add(const Duration(days: 7)),
      HabitDurationPreset.thirtyDays => base.add(const Duration(days: 30)),
      HabitDurationPreset.ninetyDays => base.add(const Duration(days: 90)),
      HabitDurationPreset.forever => null,
    };
  }

  bool isExpired([DateTime? reference]) {
    final limit = expiresAt;
    if (limit == null) return false;
    return (reference ?? DateTime.now()).isAfter(limit);
  }

  String limitLabel([DateTime? reference]) {
    final limit = expiresAt;
    if (limit == null) return 'Forever';
    final diff = limit.difference(reference ?? DateTime.now());
    if (diff.isNegative) return 'Challenge Ended';
    if (diff.inDays >= 1) return '${diff.inDays}d left';
    return '${diff.inHours.clamp(1, 23)}h left';
  }

  bool isCompletedOn(DateTime date) => completedDays.contains(dayKey(date));

  bool isSlippedOn(DateTime date) => slippedDays.contains(dayKey(date));

  bool get isCompletedToday => isCompletedOn(DateTime.now());

  bool get isSlippedToday => isSlippedOn(DateTime.now());

  int completionsInYear(int year) {
    final prefix = '$year-';
    return completedDays.where((d) => d.startsWith(prefix)).length;
  }

  int slipsInYear(int year) {
    final prefix = '$year-';
    return slippedDays.where((d) => d.startsWith(prefix)).length;
  }

  /// Computes consecutive days completed/clean ending today (or yesterday if today is not yet logged).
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
    final nextDone = List<String>.from(completedDays);
    final nextSlips = List<String>.from(slippedDays)..remove(key);
    if (nextDone.contains(key)) {
      nextDone.remove(key);
    } else {
      nextDone.add(key);
    }
    return copyWith(completedDays: nextDone, slippedDays: nextSlips);
  }

  HabitItem toggleSlipForDate(DateTime date) {
    final key = dayKey(date);
    final nextSlips = List<String>.from(slippedDays);
    final nextDone = List<String>.from(completedDays)..remove(key);
    if (nextSlips.contains(key)) {
      nextSlips.remove(key);
    } else {
      nextSlips.add(key);
    }
    return copyWith(completedDays: nextDone, slippedDays: nextSlips);
  }

  HabitItem copyWith({
    String? id,
    String? title,
    String? subtitle,
    HabitKind? kind,
    List<String>? completedDays,
    List<String>? slippedDays,
    DateTime? createdAt,
    DateTime? expiresAt,
  }) {
    return HabitItem(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      kind: kind ?? this.kind,
      completedDays: completedDays ?? this.completedDays,
      slippedDays: slippedDays ?? this.slippedDays,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'kind': kind.name,
        'completedDays': completedDays,
        'slippedDays': slippedDays,
        'createdAt': createdAt.toIso8601String(),
        if (expiresAt != null) 'expiresAt': expiresAt!.toIso8601String(),
      };

  factory HabitItem.fromMap(Map<String, dynamic> map) {
    final rawExpiry = map['expiresAt'] as String?;
    return HabitItem(
      id: map['id'] as String,
      title: map['title'] as String,
      subtitle: (map['subtitle'] as String?) ?? '',
      kind: HabitKind.values.firstWhere(
        (k) => k.name == map['kind'],
        orElse: () => HabitKind.good,
      ),
      completedDays: List<String>.from(
        (map['completedDays'] as List<dynamic>?) ?? const [],
      ),
      slippedDays: List<String>.from(
        (map['slippedDays'] as List<dynamic>?) ?? const [],
      ),
      createdAt: DateTime.tryParse((map['createdAt'] as String?) ?? '') ??
          DateTime.now(),
      expiresAt: rawExpiry != null ? DateTime.tryParse(rawExpiry) : null,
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
