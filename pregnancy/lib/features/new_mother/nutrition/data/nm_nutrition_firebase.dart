import '../../../../core/services/user_repository.dart';
import '../models/diet_plan_model.dart';
import '../models/meal_model.dart';
import 'weekly_diet_plan_data.dart';

/// Firebase helpers for New Mother Nutrition & Diet.
abstract final class NmNutritionFirebase {
  static const journeyId = 'new_mother';
  static const planId = 'nutrition';
  static const hubBookmarkKey = 'hub';
  static const fullPlanBookmarkKey = 'fullPlan';

  static DateTime weekDateForDayIndex(int dayIndex) {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    return monday.add(Duration(days: dayIndex.clamp(0, 6)));
  }

  static String dateKeyForDayIndex(int dayIndex) =>
      UserRepository.dailyTaskDateKey(weekDateForDayIndex(dayIndex));

  static int dayIndexForMeal(WeeklyDietPlan plan, String mealId) {
    for (final day in plan.days) {
      if (day.meals.any((m) => m.id == mealId)) return day.dayIndex;
    }
    return (DateTime.now().weekday - 1).clamp(0, 6);
  }

  static Future<Map<String, bool>> loadWeekCompletions() async {
    final repo = UserRepository.instance;
    final maps = await Future.wait([
      for (var i = 0; i < 7; i++)
        repo.getMealPlanCompletion(
          journeyId: journeyId,
          planId: planId,
          dateKey: dateKeyForDayIndex(i),
        ),
    ]);
    final merged = <String, bool>{};
    for (final map in maps) {
      merged.addAll(map);
    }
    return merged;
  }

  static Future<WeeklyDietPlan> loadPlan() async {
    final repo = UserRepository.instance;
    final base = WeeklyDietPlanData.buildDefault();
    final completions = await loadWeekCompletions();
    final mealState = await repo.getNutritionMealState(journeyId: journeyId);
    return applyState(
      plan: base,
      completions: completions,
      mealState: mealState,
    );
  }

  static WeeklyDietPlan applyState({
    required WeeklyDietPlan plan,
    required Map<String, bool> completions,
    required Map<String, Map<String, dynamic>> mealState,
  }) {
    final days = plan.days.map((day) {
      final meals = day.meals.map((meal) {
        final state = mealState[meal.id];
        var next = meal.copyWith(isCompleted: completions[meal.id] == true);
        if (state != null) {
          next = next.copyWith(
            isFavorite: state['fav'] == true,
            name: (state['name'] as String?)?.trim().isNotEmpty == true
                ? state['name'] as String
                : null,
            description:
                (state['description'] as String?)?.trim().isNotEmpty == true
                    ? state['description'] as String
                    : null,
            calories: (state['calories'] as num?)?.toInt(),
            protein: (state['protein'] as num?)?.toInt(),
            carbs: (state['carbs'] as num?)?.toInt(),
            imageAsset: state['imageAsset']?.toString(),
          );
        }
        return next;
      }).toList();
      return day.copyWith(meals: meals);
    }).toList();
    return WeeklyDietPlan(id: plan.id, title: plan.title, days: days);
  }

  static Future<void> setMealDone({
    required WeeklyDietPlan plan,
    required Meal meal,
    required bool done,
  }) async {
    final dayIndex = dayIndexForMeal(plan, meal.id);
    await UserRepository.instance.setMealPlanDone(
      journeyId: journeyId,
      planId: planId,
      mealId: meal.id,
      done: done,
      dateKey: dateKeyForDayIndex(dayIndex),
    );
  }

  static Future<void> persistMealMeta(Meal meal) async {
    await UserRepository.instance.upsertNutritionMealState(
      journeyId: journeyId,
      mealId: meal.id,
      entry: {
        'fav': meal.isFavorite,
        'name': meal.name,
        'description': meal.description,
        if (meal.calories != null) 'calories': meal.calories,
        if (meal.protein != null) 'protein': meal.protein,
        if (meal.carbs != null) 'carbs': meal.carbs,
        if (meal.imageAsset != null) 'imageAsset': meal.imageAsset,
      },
    );
  }

  static Future<bool> getBookmark(String key) {
    return UserRepository.instance.getNutritionBookmark(
      journeyId: journeyId,
      key: key,
    );
  }

  static Future<void> setBookmark(String key, bool value) {
    return UserRepository.instance.setNutritionBookmark(
      journeyId: journeyId,
      key: key,
      value: value,
    );
  }

  static Future<DietPreferences> loadDietPreferences() async {
    final map = await UserRepository.instance.getDietPreferences(
      journeyId: journeyId,
    );
    if (map.isEmpty) return const DietPreferences();
    return DietPreferences.fromMap(map);
  }

  static Future<void> saveDietPreferences(DietPreferences prefs) {
    return UserRepository.instance.saveDietPreferences(
      journeyId: journeyId,
      preferences: prefs.toMap(),
    );
  }
}
