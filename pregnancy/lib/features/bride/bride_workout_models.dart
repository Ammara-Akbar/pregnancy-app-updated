/// User-added bridal workout exercise.
class BrideCustomExercise {
  const BrideCustomExercise({
    required this.id,
    required this.title,
    required this.reps,
    required this.duration,
    required this.note,
    this.tip = '',
    this.tabs = const [0, 1, 2],
  });

  final String id;
  final String title;
  final String reps;
  final String duration;
  final String note;
  final String tip;
  final List<int> tabs;

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'reps': reps,
        'duration': duration,
        'note': note,
        'tip': tip,
        'tabs': tabs,
      };

  factory BrideCustomExercise.fromMap(Map<String, dynamic> map) {
    final rawTabs = map['tabs'];
    final tabs = <int>[];
    if (rawTabs is List) {
      for (final t in rawTabs) {
        if (t is num) tabs.add(t.toInt());
      }
    }
    return BrideCustomExercise(
      id: (map['id'] ?? '').toString(),
      title: (map['title'] ?? 'Exercise').toString(),
      reps: (map['reps'] ?? '').toString(),
      duration: (map['duration'] ?? '5 min').toString(),
      note: (map['note'] ?? '').toString(),
      tip: (map['tip'] ?? '').toString(),
      tabs: tabs.isEmpty ? const [0, 1, 2] : tabs,
    );
  }
}

/// Workout reminder saved from Bridal Workout.
class BrideWorkoutReminder {
  const BrideWorkoutReminder({
    required this.id,
    required this.exerciseId,
    required this.title,
    required this.hour,
    required this.minute,
    this.enabled = true,
  });

  final String id;
  final String exerciseId;
  final String title;
  final int hour;
  final int minute;
  final bool enabled;

  String get timeLabel {
    final h = hour % 12 == 0 ? 12 : hour % 12;
    final m = minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $period';
  }

  BrideWorkoutReminder copyWith({bool? enabled, int? hour, int? minute}) {
    return BrideWorkoutReminder(
      id: id,
      exerciseId: exerciseId,
      title: title,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      enabled: enabled ?? this.enabled,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'exerciseId': exerciseId,
        'title': title,
        'hour': hour,
        'minute': minute,
        'enabled': enabled,
      };

  factory BrideWorkoutReminder.fromMap(Map<String, dynamic> map) {
    return BrideWorkoutReminder(
      id: (map['id'] ?? '').toString(),
      exerciseId: (map['exerciseId'] ?? '').toString(),
      title: (map['title'] ?? 'Workout reminder').toString(),
      hour: (map['hour'] as num?)?.toInt() ?? 8,
      minute: (map['minute'] as num?)?.toInt() ?? 0,
      enabled: map['enabled'] != false,
    );
  }
}
