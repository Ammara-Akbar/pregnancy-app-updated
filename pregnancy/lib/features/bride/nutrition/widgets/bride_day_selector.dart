import 'package:flutter/material.dart';

import '../models/bride_diet_models.dart';

/// Horizontal day chips — pink selected (#C24D7F / #FFE4EE), compact text.
class BrideDaySelector extends StatelessWidget {
  const BrideDaySelector({
    super.key,
    required this.days,
    required this.selectedIndex,
    required this.onSelected,
    this.todayWeekdayIndex,
  });

  final List<BrideDayPlan> days;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  /// 0 = Monday … 6 = Sunday (DateTime.weekday - 1).
  final int? todayWeekdayIndex;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: days.length,
        separatorBuilder: (_, __) => const SizedBox(width: 7),
        itemBuilder: (context, i) {
          final day = days[i];
          final selected = i == selectedIndex;
          final isToday =
              todayWeekdayIndex != null && todayWeekdayIndex == day.dayIndex;
          final short = day.dayName.length >= 3
              ? day.dayName.substring(0, 3)
              : day.dayName;
          final sub = isToday ? 'Today' : day.dayLabel;

          return GestureDetector(
            onTap: () => onSelected(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 52,
              padding: const EdgeInsets.symmetric(vertical: 7),
              decoration: BoxDecoration(
                color: selected ? const Color(0xFFFFE4EE) : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected
                      ? const Color(0xFFF5C4D4)
                      : const Color(0xFFECE6E9),
                  width: 1,
                ),
                boxShadow: selected
                    ? null
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    short,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                      color: selected
                          ? const Color(0xFFC24D7F)
                          : const Color(0xFF3A2A35),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    sub,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      height: 1.1,
                      color: selected
                          ? const Color(0xFFC24D7F)
                          : const Color(0xFF5A4A52),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
