import 'package:flutter/material.dart';

import '../models/meal_model.dart';
import 'full_plan_meal_card.dart';

/// Hub alias — same miscarriage-style meal card as View Full Plan.
class TodayMealPlanCard extends StatelessWidget {
  const TodayMealPlanCard({
    super.key,
    required this.meal,
    this.onTap,
    this.onToggleDone,
  });

  final Meal meal;
  final VoidCallback? onTap;
  final VoidCallback? onToggleDone;

  @override
  Widget build(BuildContext context) {
    return FullPlanMealCard(
      meal: meal,
      onToggleDone: onToggleDone ?? onTap ?? () {},
    );
  }
}
