import 'package:flutter/material.dart';

import '../models/bride_diet_models.dart';

/// FullPlan-style meal card — icon left, title + description + Cal/Protein pills,
/// time top-right, circular image right. Tap toggles done.
class BrideMealCard extends StatelessWidget {
  const BrideMealCard({
    super.key,
    required this.meal,
    required this.onToggleDone,
    this.onReplace,
    this.showReplaceButton = false,
  });

  final BrideMeal meal;
  final VoidCallback onToggleDone;
  final VoidCallback? onReplace;
  final bool showReplaceButton;

  String get _title {
    if (meal.type == BrideMealType.eveningSnack ||
        meal.type == BrideMealType.midMorningSnack) {
      return 'Snack';
    }
    return meal.type.label;
  }

  Color get _iconFg {
    switch (meal.type) {
      case BrideMealType.breakfast:
        return const Color(0xFFE85A8A);
      case BrideMealType.lunch:
        return const Color(0xFFF0A020);
      case BrideMealType.midMorningSnack:
      case BrideMealType.eveningSnack:
        return const Color(0xFF4CAF70);
      case BrideMealType.dinner:
        return const Color(0xFF8B7EC8);
      case BrideMealType.beforeBed:
        return const Color(0xFF7B8FD0);
    }
  }

  Color get _iconBg {
    switch (meal.type) {
      case BrideMealType.breakfast:
        return const Color(0xFFFFE8F0);
      case BrideMealType.lunch:
        return const Color(0xFFFFF3D6);
      case BrideMealType.midMorningSnack:
      case BrideMealType.eveningSnack:
        return const Color(0xFFE6F6EC);
      case BrideMealType.dinner:
        return const Color(0xFFF0EBFB);
      case BrideMealType.beforeBed:
        return const Color(0xFFE8EEF8);
    }
  }

  String get _imageAsset {
    if (meal.imageAsset != null && meal.imageAsset!.isNotEmpty) {
      return meal.imageAsset!;
    }
    switch (meal.type) {
      case BrideMealType.breakfast:
        return 'assets/images/nm_meal_breakfast.png';
      case BrideMealType.lunch:
        return 'assets/images/nm_meal_lunch.png';
      case BrideMealType.midMorningSnack:
      case BrideMealType.eveningSnack:
        return 'assets/images/nm_meal_snack.png';
      case BrideMealType.dinner:
        return 'assets/images/nm_meal_dinner.png';
      case BrideMealType.beforeBed:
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
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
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
                              _title,
                              style: const TextStyle(
                                fontSize: 15,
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
                                if (showReplaceButton && onReplace != null)
                                  GestureDetector(
                                    onTap: onReplace,
                                    child: const _Pill(
                                      label: 'Replace',
                                      bg: Color(0xFFFFE4EE),
                                      fg: Color(0xFFC24D7F),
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
