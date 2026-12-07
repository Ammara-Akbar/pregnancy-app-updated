import 'package:flutter/material.dart';

import 'nutrition/screens/bride_nutrition_diet_screen.dart';

/// Bridal Nutrition & Diet hub — weekly wellness meal plan.
/// Kept as [BrideDietNutritionScreen] so existing navigation keeps working.
class BrideDietNutritionScreen extends StatelessWidget {
  const BrideDietNutritionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const BrideNutritionDietScreen();
  }
}
