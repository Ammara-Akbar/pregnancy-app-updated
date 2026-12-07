import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/theme/app_colors.dart';
import 'nutrition/screens/pregnancy_nutrition_diet_screen.dart';
import 'pregnant_needs_dates_gate.dart';
import 'pregnant_update_pregnancy_date_sheet.dart';

/// Legacy entry — opens the Pregnancy Nutrition & Diet weekly plan experience.
class PregnantDietScreen extends StatelessWidget {
  const PregnantDietScreen({super.key, required this.weeksPregnant});

  final int weeksPregnant;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: UserPreferences.instance,
      builder: (context, _) {
        if (!UserPreferences.instance.hasPregnancyDates) {
          return Scaffold(
            backgroundColor: AppColors.softPink,
            appBar: AppBar(
              backgroundColor: AppColors.softPink,
              elevation: 0,
              leading: IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 18,
                  color: AppColors.textDark,
                ),
              ),
              title: const Text(
                'Nutrition & Diet',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              centerTitle: true,
            ),
            body: PregnantNeedsDatesBody(
              message:
                  'Trimester meal plans are tailored to your pregnancy week. Add your date to unlock them.',
              onAddDates: () => showUpdatePregnancyDateSheet(context),
            ),
          );
        }
        return PregnancyNutritionDietScreen(weeksPregnant: weeksPregnant);
      },
    );
  }
}
