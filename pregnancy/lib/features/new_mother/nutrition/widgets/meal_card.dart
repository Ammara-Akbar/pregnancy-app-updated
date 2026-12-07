import 'package:flutter/material.dart';

import '../models/meal_model.dart';

class MealCard extends StatelessWidget {
  const MealCard({
    super.key,
    required this.meal,
    required this.expanded,
    required this.onToggleExpand,
    required this.onToggleDone,
    required this.onToggleFavorite,
    required this.onReplace,
    this.compact = false,
  });

  final Meal meal;
  final bool expanded;
  final bool compact;
  final VoidCallback onToggleExpand;
  final VoidCallback onToggleDone;
  final VoidCallback onToggleFavorite;
  final VoidCallback onReplace;

  Color get _typeColor {
    switch (meal.type) {
      case MealType.breakfast:
        return const Color(0xFFE86B6B);
      case MealType.morningSnack:
        return const Color(0xFFE8A83A);
      case MealType.lunch:
        return const Color(0xFFE8913A);
      case MealType.eveningSnack:
        return const Color(0xFF5BA88A);
      case MealType.dinner:
        return const Color(0xFF5B8FB8);
      case MealType.beforeBed:
        return const Color(0xFF8B4F9A);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _typeColor;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onToggleExpand,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFF3D6E2), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFC24D7F).withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                meal.type.label,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF3A2A35),
                                ),
                              ),
                            ),
                            Text(
                              meal.time,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF8A7A84),
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: onToggleDone,
                              child: Icon(
                                meal.isCompleted
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                color: meal.isCompleted
                                    ? const Color(0xFF2E9E6F)
                                    : const Color(0xFFD0C4CC),
                                size: 24,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          compact ? meal.name : meal.description,
                          maxLines: expanded ? 4 : 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            height: 1.35,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF6B4A5A),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  ClipOval(
                    child: Image.asset(
                      meal.imageAsset ??
                          'assets/images/bride_meal_breakfast.png',
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 56,
                        height: 56,
                        color: const Color(0xFFFFE4EE),
                        child: Icon(Icons.restaurant_rounded, color: color),
                      ),
                    ),
                  ),
                ],
              ),
              if (expanded) ...[
                const SizedBox(height: 12),
                const Divider(height: 1, color: Color(0xFFF3D6E2)),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    meal.name,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF3A2A35),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (meal.calories != null)
                      _Chip(label: '${meal.calories} kcal'),
                    if (meal.protein != null)
                      _Chip(label: 'Protein ${meal.protein} g'),
                    if (meal.carbs != null)
                      _Chip(label: 'Carbs ${meal.carbs} g'),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: onToggleFavorite,
                      icon: Icon(
                        meal.isFavorite
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        size: 18,
                        color: const Color(0xFFC24D7F),
                      ),
                      label: Text(
                        meal.isFavorite ? 'Saved' : 'Save',
                        style: const TextStyle(
                          color: Color(0xFFC24D7F),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: onReplace,
                      child: const Text(
                        'Replace Meal',
                        style: TextStyle(
                          color: Color(0xFFC24D7F),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0F5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF3D6E2)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: Color(0xFF6B4A5A),
        ),
      ),
    );
  }
}
