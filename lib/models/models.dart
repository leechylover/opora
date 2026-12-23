import 'package:flutter/material.dart';

/// Одна запись дневника настроения.
@immutable
class MoodEntry {
  const MoodEntry({
    required this.id,
    required this.moodIndex,
    required this.timestamp,
    this.note = '',
  });

  final String id;

  /// 0..4 — от «очень тяжело» до «отлично».
  final int moodIndex;
  final DateTime timestamp;
  final String note;

  Map<String, dynamic> toJson() => {
        'id': id,
        'mood': moodIndex,
        'ts': timestamp.millisecondsSinceEpoch,
        'note': note,
      };

  static MoodEntry fromJson(Map<String, dynamic> json) => MoodEntry(
        id: (json['id'] as String?) ?? '',
        moodIndex: (json['mood'] as num?)?.toInt() ?? 2,
        timestamp: DateTime.fromMillisecondsSinceEpoch(
          (json['ts'] as num?)?.toInt() ?? 0,
        ),
        note: (json['note'] as String?) ?? '',
      );

  MoodEntry copyWith({int? moodIndex, String? note}) => MoodEntry(
        id: id,
        moodIndex: moodIndex ?? this.moodIndex,
        timestamp: timestamp,
        note: note ?? this.note,
      );

  /// Русские подписи к каждой оценке.
  static const List<String> labels = [
    'Очень тяжело',
    'Тревожно',
    'Нормально',
    'Спокойно',
    'Отлично',
  ];

  static const List<String> emojis = ['😫', '😰', '😐', '😌', '🤩'];

  String get label => labels[moodIndex.clamp(0, 4)];
  String get emoji => emojis[moodIndex.clamp(0, 4)];
}

/// Один микро-шаг разбитой задачи.
@immutable
class MicroStep {
  const MicroStep({
    required this.title,
    required this.minutes,
    this.done = false,
  });

  final String title;
  final int minutes;
  final bool done;

  MicroStep copyWith({bool? done, String? title, int? minutes}) => MicroStep(
        title: title ?? this.title,
        minutes: minutes ?? this.minutes,
        done: done ?? this.done,
      );

  Map<String, dynamic> toJson() => {
        'title': title,
        'min': minutes,
        'done': done,
      };

  static MicroStep fromJson(Map<String, dynamic> json) => MicroStep(
        title: (json['title'] as String?) ?? '',
        minutes: (json['min'] as num?)?.toInt() ?? 5,
        done: (json['done'] as bool?) ?? false,
      );
}

/// Разбитая задача целиком.
@immutable
class BrokenTask {
  const BrokenTask({
    required this.id,
    required this.source,
    required this.steps,
    required this.createdAt,
  });

  final String id;
  final String source;
  final List<MicroStep> steps;
  final DateTime createdAt;

  bool get isComplete => steps.every((s) => s.done);

  BrokenTask copyWith({List<MicroStep>? steps}) => BrokenTask(
        id: id,
        source: source,
        steps: steps ?? this.steps,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'source': source,
        'steps': steps.map((s) => s.toJson()).toList(),
        'ts': createdAt.millisecondsSinceEpoch,
      };

  static BrokenTask fromJson(Map<String, dynamic> json) => BrokenTask(
        id: (json['id'] as String?) ?? '',
        source: (json['source'] as String?) ?? '',
        steps: ((json['steps'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => MicroStep.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          (json['ts'] as num?)?.toInt() ?? 0,
        ),
      );
}
