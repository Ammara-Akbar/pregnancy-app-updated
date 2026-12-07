import 'package:flutter/material.dart';

import 'bride_diet_nutrition_screen.dart';

/// Legacy entry — redirects to the new bridal Nutrition & Diet weekly plan.
class BrideNutritionGuideScreen extends StatelessWidget {
  const BrideNutritionGuideScreen({super.key, this.journeyId = 'bride'});

  final String journeyId;

  @override
  Widget build(BuildContext context) {
    return const BrideDietNutritionScreen();
  }
}
