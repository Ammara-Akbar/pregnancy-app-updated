class PregnantTaskDayInsight {
  const PregnantTaskDayInsight({
    required this.dateKey,
    required this.label,
    required this.completed,
    required this.total,
    required this.percent,
    required this.hasData,
  });

  final String dateKey;
  final String label;
  final int completed;
  final int total;
  final double percent;
  final bool hasData;

  factory PregnantTaskDayInsight.fromMap(Map<String, dynamic> map) {
    final completed = (map['completed'] as num?)?.toInt() ?? 0;
    final total = (map['total'] as num?)?.toInt() ?? 0;
    return PregnantTaskDayInsight(
      dateKey: map['date']?.toString() ?? '',
      label: map['label']?.toString() ?? '',
      completed: completed,
      total: total <= 0 ? 6 : total,
      percent: (map['percent'] as num?)?.toDouble() ??
          (total <= 0 ? 0 : completed / total),
      hasData: map['hasData'] == true,
    );
  }
}
