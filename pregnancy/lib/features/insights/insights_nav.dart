import 'package:flutter/material.dart';

import '../bride/bride_articles_screen.dart';
import '../bride/bride_nutrition_guide_screen.dart';
import '../bride/bride_skincare_guide_screen.dart';
import '../bride/bride_sleep_tracker_screen.dart';
import '../bride/bride_workout_plan_screen.dart';
import '../miscarriage/miscarriage_emotional_support_screen.dart';
import '../miscarriage/miscarriage_medical_guidance_screen.dart';
import '../miscarriage/miscarriage_nutrition_guide_screen.dart';
import '../miscarriage/miscarriage_prevention_screen.dart';
import '../miscarriage/miscarriage_recovery_timeline_screen.dart';
import '../new_mother/new_mother_baby_sleep_tracker_screen.dart';
import '../new_mother/new_mother_feeding_tracker_screen.dart';
import '../new_mother/new_mother_physical_recovery_screen.dart';
import '../new_mother/new_mother_pp_tips_screen.dart';
import '../new_mother/new_mother_postpartum_exercises_screen.dart';
import '../pregnant/pregnant_baby_tracker_screen.dart';
import '../pregnant/pregnant_breathing_screen.dart';
import '../pregnant/pregnant_diet_screen.dart';
import '../pregnant/pregnant_energy_support_screen.dart';
import '../pregnant/pregnant_kick_awareness_screen.dart';
import '../pregnant/pregnant_pain_assessment_screen.dart';
import '../pregnant/pregnant_sleep_recovery_screen.dart';
import '../pregnant/pregnant_symptoms_log_screen.dart';
import '../pregnant/pregnant_vitamins_screen.dart';
import 'insights_article_detail_screen.dart';
import 'insights_data.dart';

abstract final class InsightsNav {
  static Future<void> openCard(
    BuildContext context,
    InsightsCard card, {
    int weeksPregnant = 12,
  }) async {
    // Always prefer a professional women’s health guide document.
    final article = InsightsCatalog.articleForCard(card);
    if (article != null) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => InsightsArticleDetailScreen(article: article),
        ),
      );
      return;
    }

    return openRoute(
      context,
      card.route,
      articleId: card.articleId,
      weeksPregnant: weeksPregnant,
    );
  }

  static Future<void> openRoute(
    BuildContext context,
    InsightsRoute route, {
    String? articleId,
    int weeksPregnant = 12,
  }) async {
    if (route == InsightsRoute.article) {
      final id = articleId;
      if (id == null) return;
      final article = InsightsCatalog.articleById(id);
      if (article == null) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => InsightsArticleDetailScreen(article: article),
        ),
      );
      return;
    }

    final Widget page = switch (route) {
      InsightsRoute.article => const SizedBox.shrink(),
      InsightsRoute.brideNutrition => const BrideNutritionGuideScreen(),
      InsightsRoute.brideSkincare => const BrideSkincareGuideScreen(),
      InsightsRoute.brideWorkout => const BrideWorkoutPlanScreen(),
      InsightsRoute.brideSleep => const BrideSleepTrackerScreen(),
      InsightsRoute.brideArticles => const BrideArticlesScreen(),
      InsightsRoute.pregnantSymptoms => const PregnantSymptomsLogScreen(),
      InsightsRoute.pregnantSleep => const PregnantSleepRecoveryScreen(),
      InsightsRoute.pregnantDiet =>
        PregnantDietScreen(weeksPregnant: weeksPregnant),
      InsightsRoute.pregnantVitamins =>
        PregnantVitaminsScreen(weeksPregnant: weeksPregnant),
      InsightsRoute.pregnantKicks => const PregnantKickAwarenessScreen(),
      InsightsRoute.pregnantBreathing => const PregnantBreathingScreen(),
      InsightsRoute.pregnantPain => const PregnantPainAssessmentScreen(),
      InsightsRoute.pregnantEnergy => const PregnantEnergySupportScreen(),
      InsightsRoute.pregnantBabyGrowth =>
        PregnantBabyTrackerScreen(weeksPregnant: weeksPregnant),
      InsightsRoute.newMotherFeeding => const NewMotherFeedingTrackerScreen(),
      InsightsRoute.newMotherRecovery =>
        const NewMotherPhysicalRecoveryScreen(),
      InsightsRoute.newMotherSleep => const NewMotherBabySleepTrackerScreen(),
      InsightsRoute.newMotherExercises =>
        const NewMotherPostpartumExercisesScreen(),
      InsightsRoute.newMotherTips => const NewMotherPpTipsScreen(),
      InsightsRoute.miscarriageEmotional =>
        const MiscarriageEmotionalSupportScreen(),
      InsightsRoute.miscarriageRecovery =>
        const MiscarriageRecoveryTimelineScreen(),
      InsightsRoute.miscarriageNutrition =>
        const MiscarriageNutritionGuideScreen(),
      InsightsRoute.miscarriageMedical =>
        const MiscarriageMedicalGuidanceScreen(),
      InsightsRoute.miscarriagePrevention =>
        const MiscarriagePreventionScreen(),
    };

    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => page),
    );
  }
}
