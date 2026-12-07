import 'package:flutter/material.dart';

import '../models/pregnancy_diet_models.dart';

class PregnancyMealCard extends StatelessWidget {
  const PregnancyMealCard({
    super.key,
    required this.meal,
    required this.onToggleDone,
    this.onReplace,
    this.showReplaceButton = false,
  });

  final PregnancyMeal meal;
  final VoidCallback onToggleDone;
  final VoidCallback? onReplace;
  final bool showReplaceButton;

  Color get _iconFg {
    switch (meal.type) {
      case PregnancyMealType.breakfast:
        return const Color(0xFFE85A8A);
      case PregnancyMealType.lunch:
        return const Color(0xFFF0A020);
      case PregnancyMealType.morningSnack:
      case PregnancyMealType.eveningSnack:
        return const Color(0xFF4CAF70);
      case PregnancyMealType.dinner:
        return const Color(0xFF8B7EC8);
      case PregnancyMealType.beforeBed:
        return const Color(0xFF7B8FD0);
    }
  }

  Color get _iconBg {
    switch (meal.type) {
      case PregnancyMealType.breakfast:
        return const Color(0xFFFFE8F0);
      case PregnancyMealType.lunch:
        return const Color(0xFFFFF3D6);
      case PregnancyMealType.morningSnack:
      case PregnancyMealType.eveningSnack:
        return const Color(0xFFE6F6EC);
      case PregnancyMealType.dinner:
        return const Color(0xFFF0EBFB);
      case PregnancyMealType.beforeBed:
        return const Color(0xFFE8EEF8);
    }
  }

  String get _imageAsset {
    if (meal.imageAsset != null && meal.imageAsset!.isNotEmpty) {
      return meal.imageAsset!;
    }
    switch (meal.type) {
      case PregnancyMealType.breakfast:
        return 'assets/images/nm_meal_breakfast.png';
      case PregnancyMealType.lunch:
        return 'assets/images/nm_meal_lunch.png';
      case PregnancyMealType.morningSnack:
      case PregnancyMealType.eveningSnack:
        return 'assets/images/nm_meal_snack.png';
      case PregnancyMealType.dinner:
        return 'assets/images/nm_meal_dinner.png';
      case PregnancyMealType.beforeBed:
        return 'assets/images/nm_meal_before_bed.png';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onToggleDone,
        onLongPress: onReplace,
        borderRadius: BorderRadius.circular(22),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: meal.isCompleted
                ? const Color(0xFFF7FFF9)
                : Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: meal.isCompleted
                ? Border.all(color: const Color(0xFFB8E0C8))
                : null,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              meal.type.label,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFC24D7F),
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              meal.name,
                              softWrap: true,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1F1A22),
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              meal.description,
                              softWrap: true,
                              style: const TextStyle(
                                fontSize: 11.5,
                                height: 1.3,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF4A4148),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 5,
                              runSpacing: 5,
                              children: [
                                if (meal.calories != null)
                                  _Pill(
                                    label: '${meal.calories} Cal',
                                    bg: const Color(0xFFFCE4EC),
                                    fg: const Color(0xFFD81B60),
                                  ),
                                if (meal.protein != null)
                                  _Pill(
                                    label: '${meal.protein}g Protein',
                                    bg: const Color(0xFFE8F5E9),
                                    fg: const Color(0xFF2E7D32),
                                  ),
                                if (meal.carbs != null)
                                  _Pill(
                                    label: '${meal.carbs}g Carbs',
                                    bg: const Color(0xFFFFF3E0),
                                    fg: const Color(0xFFE65100),
                                  ),
                                if (showReplaceButton && onReplace != null)
                                  GestureDetector(
                                    onTap: onReplace,
                                    child: const _Pill(
                                      label: 'Replace',
                                      bg: Color(0xFFFFE4EE),
                                      fg: Color(0xFFC24D7F),
                                    ),
                                  ),
                                GestureDetector(
                                  onTap: onToggleDone,
                                  child: _Pill(
                                    label: meal.isCompleted
                                        ? 'Done ✓'
                                        : 'Mark as Done ✓',
                                    bg: meal.isCompleted
                                        ? const Color(0xFFE8F5E9)
                                        : const Color(0xFFF0F0F4),
                                    fg: meal.isCompleted
                                        ? const Color(0xFF2E7D32)
                                        : const Color(0xFF5A4A52),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const SizedBox(width: 78, height: 86),
                  ],
                ),
              ),
              Positioned(
                top: 14,
                right: 16,
                child: Text(
                  meal.time,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF8A8088),
                  ),
                ),
              ),
              Positioned(
                right: 14,
                top: 34,
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.10),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      _imageAsset,
                      width: 72,
                      height: 72,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: _iconBg,
                        child: Icon(Icons.restaurant_rounded, color: _iconFg),
                      ),
                    ),
                  ),
                ),
              ),
              if (meal.isCompleted)
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: Color(0xFF2E9E6F),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.bg,
    required this.fg,
  });

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
