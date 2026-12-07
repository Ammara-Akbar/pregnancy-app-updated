import 'package:flutter/material.dart';

import 'bride_diet_nutrition_screen.dart';

/// Legacy diet planner — opens the bridal Nutrition & Diet weekly plan.
class BrideDietPlannerScreen extends StatelessWidget {
  const BrideDietPlannerScreen({super.key, this.journeyId = 'bride'});

  final String journeyId;

  @override
  Widget build(BuildContext context) {
    return const BrideDietNutritionScreen();
  }
}
