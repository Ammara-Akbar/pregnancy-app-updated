/// Custom bridal meal entry (user-added).
class BrideCustomMeal {
  const BrideCustomMeal({
    required this.id,
    required this.title,
    required this.detail,
    required this.timeLabel,
    this.hour = 12,
    this.minute = 0,
  });

  final String id;
  final String title;
  final String detail;
  final String timeLabel;
  final int hour;
  final int minute;

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'detail': detail,
        'timeLabel': timeLabel,
        'hour': hour,
        'minute': minute,
      };

  factory BrideCustomMeal.fromMap(Map<String, dynamic> map) {
    return BrideCustomMeal(
      id: (map['id'] ?? '').toString(),
      title: (map['title'] ?? 'Meal').toString(),
      detail: (map['detail'] ?? '').toString(),
      timeLabel: (map['timeLabel'] ?? '').toString(),
      hour: (map['hour'] as num?)?.toInt() ?? 12,
      minute: (map['minute'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Meal reminder saved from the Nutrition Guide.
class BrideMealReminder {
  const BrideMealReminder({
    required this.id,
    required this.mealId,
    required this.title,
    required this.hour,
    required this.minute,
    this.enabled = true,
  });

  final String id;
  final String mealId;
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

  BrideMealReminder copyWith({bool? enabled, int? hour, int? minute}) {
    return BrideMealReminder(
      id: id,
      mealId: mealId,
      title: title,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      enabled: enabled ?? this.enabled,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'mealId': mealId,
        'title': title,
        'hour': hour,
        'minute': minute,
        'enabled': enabled,
      };

  factory BrideMealReminder.fromMap(Map<String, dynamic> map) {
    return BrideMealReminder(
      id: (map['id'] ?? '').toString(),
      mealId: (map['mealId'] ?? '').toString(),
      title: (map['title'] ?? 'Meal reminder').toString(),
      hour: (map['hour'] as num?)?.toInt() ?? 8,
      minute: (map['minute'] as num?)?.toInt() ?? 0,
      enabled: map['enabled'] != false,
    );
  }
}
